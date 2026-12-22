import UIKit

final class LayersFooterView: UICollectionReusableView {
    static let identifier = "LayersFooterView"
    var addTapHandler: (() -> Void)?

    enum State {
        case trash
        case addLayer
    }
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        self.addSubview(backgroundView)
        self.addSubview(addButton)
        self.addSubview(trashImageView)
        
        self.addButton.frame = bounds
        self.trashImageView.frame = bounds
        self.backgroundView.frame = bounds

        self.addButton.addAction(UIAction { [weak self] _ in
            self?.addTapHandler?()
        }, for: .touchUpInside)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        self.addButton.frame = bounds
    }

    private let addButton: UIButton = {
        let button = UIButton()
        button.setImage(UIImage(systemName: "plus"), for: .normal)
        return button
    }()

    let trashImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.image = UIImage(systemName: "trash")
        imageView.tintColor = .systemRed
        imageView.contentMode = .scaleAspectFit
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.isHidden = true // По умолчанию скрыта
        return imageView
    }()

    func setState(_ state: State) {
        UIView.animate(withDuration: 0.2) {
            switch state {
            case .trash:
                self.addButton.isHidden = true
                self.trashImageView.isHidden = false
                self.backgroundColor = .systemRed.withAlphaComponent(0.15)
                self.trashImageView.transform = CGAffineTransform(scaleX: 0.7, y: 0.7)
            case .addLayer:
                self.addButton.isHidden = false
                self.trashImageView.isHidden = true
                self.backgroundColor = .clear
            }
        }
    }
    
    // Метод для визуального переключения футера в режим удаления
    func setDragOverState(isOver: Bool) {
        UIView.animate(withDuration: 0.2) {
            if isOver {
                self.trashImageView.transform = .identity
            } else {
                self.trashImageView.transform = CGAffineTransform(scaleX: 0.7, y: 0.7)
            }
        }
    }

    private let backgroundView: UIView = UIVisualEffectView.systemUltraThinMaterial
}
