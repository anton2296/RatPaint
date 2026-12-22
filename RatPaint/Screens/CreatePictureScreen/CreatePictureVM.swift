import SwiftUI
import Combine

final class CreatePictureVM: ObservableObject {
    @Published var width: Double? = UIScreen.main.nativeBounds.width
    @Published var height: Double? = UIScreen.main.nativeBounds.height
    var validateResult: Result<CGSize, CreatePictureError>?

    init() {
        self.subscribeToSize()
    }

    func swapDimensions() {
        let width = self.width
        let height = self.height
        self.height = width
        self.width = height
    }

    private func subscribeToSize() {
        Publishers.CombineLatest($width, $height)
            .sink { (width, height) in
                self.validateResult = self.validateSize(width: width, height: height)
            }
            .store(in: &cancellables)
    }

    private func validateSize(width: Double?, height: Double?) -> Result<CGSize, CreatePictureError> {
        guard let width = width, let height = height else {
            return .failure(.isNill)
        }
        if width * height > screenSize.width * screenSize.height * 5 {
            return .failure(.toLage)
        }
        if width * height < 200 {
            return .failure(.toSmall)
        }
        return .success(CGSize(width: width, height: height))
    }

    private var cancellables = Set<AnyCancellable>()
    private let screenSize = UIScreen.main.nativeBounds
}

enum CreatePictureError: Error {
    case toLage
    case toSmall
    case isNill
    
    var text: String {
        switch self {
        case .toLage:
            "The size is too big.\nSelect a lower resolution."
        case .toSmall:
            "The size is too small.\nSelect a higher resolution."
        case .isNill:
            "Enter the image resolution."
        }
    }
}

extension Result {
    var isSuccess: Bool {
        switch self {
        case .success: true
        case .failure: false
        }
    }

    var isError: Bool {
        switch self {
        case .success: false
        case .failure: true
        }
    }
}
