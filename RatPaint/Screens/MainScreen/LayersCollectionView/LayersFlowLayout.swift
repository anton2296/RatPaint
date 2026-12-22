import UIKit

final class LayersFlowLayout: UICollectionViewLayout {
    
    var itemSize = CGSize(width: 100, height: 100)
    var minimumInteritemSpacing: CGFloat = 10
    var minimumLineSpacing: CGFloat = 10
    var sectionInset = UIEdgeInsets(top: 10, left: 10, bottom: 10 + 50, right: 10)
    var footerReferenceSize = CGSize(width: 0, height: 50)

    private var cache: [IndexPath: UICollectionViewLayoutAttributes] = [:]
    private var footerAttributes: UICollectionViewLayoutAttributes?
    private var contentHeight: CGFloat = 0
    private var contentWidth: CGFloat {
        guard let collectionView = collectionView else { return 0 }
        let insets = collectionView.contentInset
        return collectionView.bounds.width - (insets.left + insets.right)
    }

    override var collectionViewContentSize: CGSize {
        return CGSize(width: contentWidth, height: max(contentHeight, collectionView?.bounds.height ?? 0))
    }

    override func prepare() {
        guard let collectionView = collectionView else { return }
        cache.removeAll()
        footerAttributes = nil
        contentHeight = 0
        
        let count = collectionView.numberOfItems(inSection: 0)
        guard count > 0 else { return }
        
        let usableWidth = contentWidth - sectionInset.left - sectionInset.right
        let itemsPerRow = Int(floor((usableWidth + minimumInteritemSpacing) / (itemSize.width + minimumInteritemSpacing)))
        let maxItemsPerRow = max(1, itemsPerRow)
        
        var rows: [[IndexPath]] = []
        var currentRow: [IndexPath] = []
        
        for item in 0..<count {
            let indexPath = IndexPath(item: item, section: 0)
            currentRow.append(indexPath)
            if currentRow.count == maxItemsPerRow || item == count - 1 {
                rows.append(currentRow)
                currentRow = []
            }
        }
        
        let rowCount = CGFloat(rows.count)
        let cellsHeight = (rowCount * itemSize.height) + (max(0, rowCount - 1) * minimumLineSpacing)
        
        // ВАЖНО: Контентная высота теперь включает только ячейки и инсеты.
        // Мы НЕ прибавляем footerReferenceSize к контенту, чтобы он не создавал лишнюю зону прокрутки,
        // так как он плавает поверх.
        contentHeight = sectionInset.top + sectionInset.bottom + cellsHeight
        
        let viewHeight = collectionView.bounds.height - collectionView.contentInset.top - collectionView.contentInset.bottom
        let startYOffset = max(0, viewHeight - contentHeight)
        
        let reversedRows = rows.reversed()
        var currentY = startYOffset + contentHeight - sectionInset.bottom - itemSize.height
        
        for row in reversedRows {
            var currentX = sectionInset.left
            for indexPath in row {
                let attributes = UICollectionViewLayoutAttributes(forCellWith: indexPath)
                attributes.frame = CGRect(x: currentX, y: currentY, width: itemSize.width, height: itemSize.height)
                cache[indexPath] = attributes
                currentX += itemSize.width + minimumInteritemSpacing
            }
            currentY -= (itemSize.height + minimumLineSpacing)
        }
        
        // Расчет базовых атрибутов футера
        if footerReferenceSize.height > 0 {
            let footerIndexPath = IndexPath(item: 0, section: 0)
            footerAttributes = UICollectionViewLayoutAttributes(
                forSupplementaryViewOfKind: UICollectionView.elementKindSectionFooter,
                with: footerIndexPath
            )
            // Позиция по умолчанию (в самом низу)
            footerAttributes?.frame = CGRect(
                x: 0,
                y: contentHeight - footerReferenceSize.height,
                width: contentWidth,
                height: footerReferenceSize.height
            )
            // Задаем высокий zIndex, чтобы футер всегда перекрывал прокручиваемые ячейки
            footerAttributes?.zIndex = 10
        }
    }
    
    // 1. Метод для получения атрибутов ВСЕХ элементов в указанном квадрате
    override func layoutAttributesForElements(in rect: CGRect) -> [UICollectionViewLayoutAttributes]? {
        // Вместо жесткой фильтрации, мы берем элементы из кэша.
        // Для безопасности "липкого" футера мы также модифицируем его координаты прямо здесь.
        var visibleAttributes: [UICollectionViewLayoutAttributes] = []
        
        // Проверяем ячейки
        for attributes in cache.values {
            if attributes.frame.intersects(rect) {
                visibleAttributes.append(attributes)
            }
        }
        
        // Динамически корректируем позицию футера
        if let footerAttrs = footerAttributes, let collectionView = collectionView {
            let contentOffset = collectionView.contentOffset.y
            let boundsHeight = collectionView.bounds.height
            
            // Вычисляем нижнюю видимую границу экрана
            let bottomVisibleY = contentOffset + boundsHeight - collectionView.safeAreaInsets.bottom
            let footerY = bottomVisibleY - footerReferenceSize.height
            
            footerAttrs.frame = CGRect(
                x: collectionView.contentOffset.x,
                y: footerY,
                width: collectionView.bounds.width,
                height: footerReferenceSize.height
            )

            // Добавляем футер, только если его область пересекается с rect
            if footerAttrs.frame.intersects(rect) {
                visibleAttributes.append(footerAttrs)
            }
        }
        
        return visibleAttributes
    }

    // 2. КРИТИЧЕСКИЙ МЕТОД: Исправляет внутреннюю несогласованность UICollectionView
    override func layoutAttributesForItem(at indexPath: IndexPath) -> UICollectionViewLayoutAttributes? {
        // Если UICollectionView запрашивает атрибуты ячейки напрямую (даже за пределами rect),
        // мы ОБЯЗАНЫ вернуть их из кэша, а не отдавать nil.
        if let attributes = cache[indexPath] {
            return attributes
        }
        
        // Если вдруг кэш пуст для этого индекса (например, данные только что обновились, а prepare() еще не вызвался),
        // возвращаем дефолтные пустые атрибуты во избежание крэша:
        return UICollectionViewLayoutAttributes(forCellWith: indexPath)
    }

    override func layoutAttributesForSupplementaryView(ofKind elementKind: String, at indexPath: IndexPath) -> UICollectionViewLayoutAttributes? {
        if elementKind == UICollectionView.elementKindSectionFooter {
            return footerAttributes
        }
        return nil
    }
    
    // ВАЖНО: Возвращаем true при любом изменении bounds (скролле),
    // чтобы layoutAttributesForElements вызывался непрерывно
    override func shouldInvalidateLayout(forBoundsChange newBounds: CGRect) -> Bool {
        return true
    }
}
