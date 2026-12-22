import SwiftUI

struct LayersCollectionView: UIViewControllerRepresentable {
    @ObservedObject var pictureManager: PictureManager
    var itemSize: CGSize = CGSize(width: 40, height: 40)
    var padding: CGFloat = 12
    

    // Создаем контроллер
    func makeUIViewController(context: Context) -> LayersCollectionViewController {
        let controller = LayersCollectionViewController(
            pictureManager: self.pictureManager,
            itemSize: self.itemSize,
            padding: self.padding
        )
        controller.pictureManager = pictureManager

        return controller
    }

    // Обновляем данные в контроллере при изменении состояния в SwiftUI
    func updateUIViewController(_ uiViewController: LayersCollectionViewController, context: Context) {
        // Проверяем, изменилось ли количество элементов, чтобы избежать лишних перезагрузок
        uiViewController.collectionView.reloadData()
        
        // Передаем изменения обратно в SwiftUI, если они произошли внутри UIKit
        // (например, через контекстное меню)
        context.coordinator.parent = self
    }
    
    // Координатор нужен для отслеживания изменений внутри UIKit и передачи их в SwiftUI
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject {
        var parent: LayersCollectionView
        
        init(_ parent: LayersCollectionView) {
            self.parent = parent
        }
    }
}
