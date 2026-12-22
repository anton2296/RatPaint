import UIKit
import Combine

final class LayersCollectionViewController: UICollectionViewController {
    var pictureManager: PictureManager
    var layers: [DrawLayer] = []
    var layerIsDragHandler: (Bool) -> Void = { _ in }

    private func subsFromPictureManager() {
        self.pictureManager.$picture.sink { [weak self] pic in
            guard let self else { return }
            if pic.drawLayers != self.layers {
                self.layers = pic.drawLayers
                if self.pictureManager.selectedLayerID == nil || self.layers.contains(where: { $0.id == self.pictureManager.selectedLayerID }) {
                    self.pictureManager.selectedLayerID = self.layers.first?.id
                }
            }
            self.collectionView.reloadData()
        }
        .store(in: &cancellables)
    }

    private var cancellables = Set<AnyCancellable>()

    init(pictureManager: PictureManager,
         itemSize: CGSize,
         padding: CGFloat) {
        self.pictureManager = pictureManager
        let layout = LayersFlowLayout()
        layout.itemSize = itemSize
        layout.minimumInteritemSpacing = 12
        layout.minimumLineSpacing = 12
        layout.sectionInset = UIEdgeInsets(top: padding, left: padding, bottom: padding + 50, right: padding)
        self.pictureManager.selectedLayerID = pictureManager.picture.drawLayers.last?.id
        super.init(collectionViewLayout: layout)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        self.collectionView.backgroundColor = .clear
        self.collectionView.backgroundView = UIVisualEffectView.systemUltraThinMaterial
        self.collectionView.layer.cornerRadius = 8
        self.collectionView.layer.masksToBounds = true
        self.collectionView.layer.cornerCurve = .continuous
        
        self.collectionView.dragDelegate = self
        self.collectionView.dropDelegate = self
        self.collectionView.dragInteractionEnabled = true

        // Разрешаем только одиночное выделение
        self.collectionView.allowsMultipleSelection = false

        // Регистрация ячейки
        self.collectionView.register(
            LayersCell.self,
            forCellWithReuseIdentifier: LayersCell.identifier
        )
        // Регистрация футера
        self.collectionView.register(
            LayersFooterView.self,
            forSupplementaryViewOfKind: UICollectionView.elementKindSectionFooter,
            withReuseIdentifier: LayersFooterView.identifier
        )
        self.subsFromPictureManager()
    }
    
    // MARK: - UICollectionViewDataSource
    
    override func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return self.layers.count
    }
    
    override func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: LayersCell.identifier, for: indexPath) as? LayersCell else {
            return UICollectionViewCell()
        }
        let layer = self.layers[indexPath.item]
        cell.isSelect = layer.id == self.pictureManager.selectedLayerID
        cell.configure(with: layer)
        return cell
    }

    override func collectionView(
        _ collectionView: UICollectionView,
        viewForSupplementaryElementOfKind kind: String,
        at indexPath: IndexPath
    ) -> UICollectionReusableView {
        lazy var emptyResult = UICollectionReusableView()

        if kind == UICollectionView.elementKindSectionFooter {
            guard let footer = collectionView.dequeueReusableSupplementaryView(
                ofKind: kind,
                withReuseIdentifier: LayersFooterView.identifier,
                for: indexPath
            ) as? LayersFooterView else { return emptyResult }
            footer.addTapHandler = {
                let newLayer = DrawLayer()
                self.layers.insert(newLayer, at: 0)
                self.pictureManager.selectedLayerID = newLayer.id
                collectionView.reloadData()
                collectionView.scrollToItem(
                    at: IndexPath(item: 0, section: 0),
                    at: .top,
                    animated: true
                )
                self.pictureManager.picture.drawLayers = self.layers
            }
            // Добавляем взаимодействие Drop конкретно на футер
            let dropInteraction = UIDropInteraction(delegate: self)
            footer.addInteraction(dropInteraction)
            self.layerIsDragHandler = { isDrag in
                footer.setState(isDrag ? .trash : .addLayer)
            }
            return footer
        }

        return emptyResult
    }

    // MARK: - UICollectionViewDelegate (Выделение)
    override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let selectedLayer = self.layers[indexPath.item]
        self.pictureManager.selectedLayerID = selectedLayer.id
        self.collectionView.reloadData()
        print("Выбран слой с картинкой: \(selectedLayer.id) на индексе \(indexPath.item)")
    }

    // MARK: - UIContextMenuConfiguration (Контекстное меню по долгому нажатию)
//    override func collectionView(_ collectionView: UICollectionView, contextMenuConfigurationForItemAt indexPath: IndexPath, point: CGPoint) -> UIContextMenuConfiguration? {
//        
//        return UIContextMenuConfiguration(identifier: nil, previewProvider: nil) { [weak self] _ in
//            guard let self = self else { return nil }
//            
//            let layerItem = self.pictureManager.picture.layers[indexPath.item]
//            
//            // Действие 1: Дублировать
////            let duplicateAction = UIAction(title: "Дублировать", image: UIImage(systemName: "plus.square.on.square")) { _ in
////                self.layers.insert(DrawLayer(), at: indexPath.item)
////                collectionView.reloadData()
////            }
//
//            // Действие 2: Удалить
//            let deleteAction = UIAction(title: "Удалить", image: UIImage(systemName: "trash"), attributes: .destructive) { _ in
//                self.pictureManager.picture.layers.remove(at: indexPath.item)
//                collectionView.deleteItems(at: [indexPath])
//                self.pictureManager.removeLayer(id: layerItem.id)
//            }
//
//            return UIMenu(title: "Слой номер: \(indexPath.count)", children: [deleteAction])
//        }
//    }
}

extension LayersCollectionViewController: UICollectionViewDragDelegate {
    func collectionView(_ collectionView: UICollectionView, itemsForBeginning session: UIDragSession, at indexPath: IndexPath) -> [UIDragItem] {
        let itemProvider = NSItemProvider()
        let dragItem = UIDragItem(itemProvider: itemProvider)
        dragItem.localObject = indexPath

        // Перед началом перетаскивания принудительно сохраняем выделение ячейки,
        // чтобы приподнятое превью (preview) тоже отображалось с синей рамкой
        if let cell = collectionView.cellForItem(at: indexPath) as? LayersCell {
            dragItem.previewProvider = {
                let parameters = UIDragPreviewParameters()
                parameters.visiblePath = UIBezierPath(roundedRect: cell.bounds, cornerRadius: cell.layer.cornerRadius)
                return UIDragPreview(view: cell, parameters: parameters)
            }
        }

        return [dragItem]
    }
    
    // Новое: Вызывается ОДНОВРЕМЕННО с тем, как ячейка приподнимается над экраном
    func collectionView(_ collectionView: UICollectionView, dragSessionWillBegin session: UIDragSession) {
        self.layerIsDragHandler(true)
    }
    
    // Новое: Вызывается, когда пользователь отпустил элемент в ЛЮБОМ месте экрана (или удалил)
    func collectionView(_ collectionView: UICollectionView, dragSessionDidEnd session: UIDragSession) {
        self.layerIsDragHandler(false)
    }
}

extension LayersCollectionViewController: UICollectionViewDropDelegate {
    
    // Определяем, как система должна реагировать на перетаскивание (копирование, перемещение и т.д.)
    func collectionView(_ collectionView: UICollectionView, dropSessionDidUpdate session: UIDropSession, withDestinationIndexPath destinationIndexPath: IndexPath?) -> UICollectionViewDropProposal {
        
        // Проверяем, где находится палец. Если координата Y находится в зоне футера,
        // отменяем предложение вставки в ячейки (.cancel), чтобы они не раздвигались зря
        let location = session.location(in: collectionView)
        
        // Находим высоту зоны ячеек. Всё, что ниже — это футер
        if let layout = collectionView.collectionViewLayout as? LayersFlowLayout {
            let footerYStart = layout.collectionViewContentSize.height - layout.footerReferenceSize.height
            if location.y >= footerYStart {
                return UICollectionViewDropProposal(operation: .cancel)
            }
        }
        
        return UICollectionViewDropProposal(operation: .move, intent: .insertAtDestinationIndexPath)
    }

    // Вызывается в момент, когда пользователь отпустил ячейку
    func collectionView(_ collectionView: UICollectionView, performDropWith coordinator: UICollectionViewDropCoordinator) {
        
        guard let destinationIndexPath = coordinator.destinationIndexPath else { return }
        guard let dragItem = coordinator.items.first,
              let sourceIndexPath = dragItem.dragItem.localObject as? IndexPath else { return }
        
        // 1. Перемещаем элемент в массиве данных ДО начала анимаций UIKit
        let movedItem = self.layers.remove(at: sourceIndexPath.item)
        self.layers.insert(movedItem, at: destinationIndexPath.item)
        
        // 2. Анимируем перемещение с помощью drop-координатора
        // Метод drop(_:toItemAt:) внутри batchUpdates связывает системную анимацию перетаскивания с изменением разметки
        collectionView.performBatchUpdates({
            collectionView.moveItem(at: sourceIndexPath, to: destinationIndexPath)
        }, completion: { [weak self] _ in
            guard let self = self else { return }
            
            // 3. Вместо reloadData() мы точечно обновляем отображение рамки у перенесенной ячейки,
            // чтобы не ломать анимацию «приземления» (drop)
            if let cell = collectionView.cellForItem(at: destinationIndexPath) as? LayersCell {
                cell.configure(with: self.layers[destinationIndexPath.item])
            }
            
            // 4. Синхронизируем состояние со SwiftUI
            self.pictureManager.picture.drawLayers = self.layers
        })
        
        // 5. ВАЖНО: Вызываем этот метод СРАЗУ, параллельно с performBatchUpdates,
        // чтобы система знала, куда именно должен мягко "приземлиться" эскиз ячейки под пальцем
        coordinator.drop(dragItem.dragItem, toItemAt: destinationIndexPath)
    }
}

extension LayersCollectionViewController: UIDropInteractionDelegate {
    
    // Проверяем, может ли футер принять этот тип данных (перемещение внутри приложения)
    func dropInteraction(_ interaction: UIDropInteraction, canHandle session: UIDropSession) -> Bool {
        return session.localDragSession != nil
    }
    
    // Палец зашел в область футера -> включаем иконку урны
    func dropInteraction(_ interaction: UIDropInteraction, sessionDidEnter session: UIDropSession) {
        if let footerView = interaction.view as? LayersFooterView {
            footerView.setDragOverState(isOver: true)
        }
    }
    
    // Палец двигается над футером -> сообщаем системе, что мы хотим переместить (.move) элемент сюда
    func dropInteraction(_ interaction: UIDropInteraction, sessionDidUpdate session: UIDropSession) -> UIDropProposal {
        return UIDropProposal(operation: .move)
    }
    
    // Палец вышел за пределы футера -> возвращаем обычный текст
    func dropInteraction(_ interaction: UIDropInteraction, sessionDidExit session: UIDropSession) {
        if let footerView = interaction.view as? LayersFooterView {
            footerView.setDragOverState(isOver: false)
        }
    }
    
    // Пользователь ОТПУСТИЛ палец над футером -> удаляем слой
    func dropInteraction(_ interaction: UIDropInteraction, performDrop session: UIDropSession) {
        // Возвращаем футер в исходное состояние
        if let footerView = interaction.view as? LayersFooterView {
            footerView.setDragOverState(isOver: false)
        }
        
        // Находим исходный IndexPath перетаскиваемого элемента через localObject
        guard let dragItem = session.items.first,
              let sourceIndexPath = dragItem.localObject as? IndexPath else { return }
        
        // Выполняем анимированное удаление
        collectionView.performBatchUpdates({
            // 1. Удаляем элемент из массива данных
            let removeLayer = self.layers.remove(at: sourceIndexPath.item)
            if removeLayer.id == self.pictureManager.selectedLayerID {
                self.pictureManager.selectedLayerID = self.layers.first?.id
            }
            
            // 2. Анимируем удаление ячейки из UICollectionView
            collectionView.deleteItems(at: [sourceIndexPath])
        }, completion: { [weak self] _ in
            guard let self = self else { return }

            // 4. Синхронизируем изменения со SwiftUI
            self.pictureManager.picture.drawLayers = self.layers
            self.collectionView.reloadData()
        })
    }
    
    // Если дроп отменился (пользователь унес палец обратно на ячейки), возвращаем дизайн футера
    func dropInteraction(_ interaction: UIDropInteraction, sessionDidEnd session: UIDropSession) {
        if let footerView = interaction.view as? LayersFooterView {
            footerView.setDragOverState(isOver: false)
        }
    }
}
