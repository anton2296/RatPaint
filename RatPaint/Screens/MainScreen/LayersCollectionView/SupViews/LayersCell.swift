import UIKit

class LayersCell: UICollectionViewCell {
    static let identifier = "LayersCell"
    
    let imageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        imageView.clipsToBounds = true
        imageView.translatesAutoresizingMaskIntoConstraints = false
        return imageView
    }()
    let label = UILabel()

    var isSelect: Bool = false {
        didSet {
            // Подсветка при выделении
            layer.borderWidth = self.isSelect ? 3.0 : 0.0
            layer.borderColor = UIColor.systemBlue.cgColor
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.addSubview(imageView)
        self.backgroundView = UIVisualEffectView.systemUltraThinMaterial
        self.layer.cornerRadius = 8
        self.layer.masksToBounds = true
        self.layer.cornerCurve = .continuous
        
        NSLayoutConstraint.activate([
            imageView.topAnchor.constraint(equalTo: contentView.topAnchor),
            imageView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            imageView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            imageView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor)
        ])
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func configure(with layer: DrawLayer) {
        guard let texture = layer.texture,
              let ciImage = CIImage(mtlTexture: texture) else {
            imageView.image = UIImage()
            return
        }
        imageView.image = UIImage(ciImage: ciImage)
    }
}
