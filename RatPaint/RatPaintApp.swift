import SwiftUI

enum InitialScreen {
    case start
    case main(picture: Picture)
}

@main
struct RatPaintApp: App {
    var body: some Scene {
        WindowGroup {
            switch self.initialScreen {
            case .main(let picture):
                MainView(vm: MainViewModel(picture: picture))
            case .start:
                StartView(selectPictureHandler: { picture in
                    self.initialScreen = .main(picture: picture)
                })
            }
        }
    }

    @State private var initialScreen: InitialScreen = .start
}
