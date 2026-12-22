import CoreGraphics
import Metal
import Combine

enum BrushSetting: String, Equatable {
    case thickness = "thickness"
    case transparency = "transparency"
    
    // при изменении настройки, указыввет что нужно менять, отрисовку или геометрию
    var relations: [Relations] {
        switch self {
        case .thickness:
            [.geometry]
        case .transparency:
            [.rendering]
        }
    }
    
    enum Relations {
        case geometry
        case rendering
    }
}

final class BrushManager: ObservableObject {
    @Published var selectedBrush: BrushType = .pan
    @Published var drawer: Drawer?

    init(pixelFormat: MTLPixelFormat) {
        // тут сделаем BrushSettingsStore и будем брать значения от туда
        // gjrf vjrb
        self.brushesSettings = [
            .airbrush: [
                BrushSetting.thickness: 200 as Float,
                BrushSetting.transparency: 0.5 as Float,
            ],
            .pan: [
                BrushSetting.thickness: 200 as Float
            ]
        ]
        self.pixelFormat = pixelFormat
        self.subscribeToSelectedBrush()
        self.subscribeToBrushesSettings()
    }

    func getBrushSetting(from key: BrushType? = nil) -> [BrushSetting: any BrushSettingResult] {
        self.brushesSettings[key ?? selectedBrush] ?? [:]
    }

    func setBrushSetting(from key: BrushType? = nil, newValue: [BrushSetting: any BrushSettingResult]) {
        self.brushesSettings[key ?? selectedBrush] = newValue
    }

    private func subscribeToSelectedBrush() {
        self.subscriptionToSelectedBrush = self.$selectedBrush.sink { [weak self] newType in
            guard let self else { return }
            self.drawer = Drawer(
                pixelFormat: pixelFormat,
                brushType: newType,
                settings: self.getBrushSetting(from: newType)
            )
        }
    }

    private func subscribeToBrushesSettings() {
        self.subscriptionToBrushesSettings = self.$brushesSettings
            .sink { [weak self] newValue in
                guard let self,
                      let newSettings = newValue[self.selectedBrush]
                else { return }
                self.drawer?.settings = newSettings
        }
    }

    private var pixelFormat: MTLPixelFormat
    private var subscriptionToBrushesSettings: AnyCancellable?
    private var subscriptionToSelectedBrush: AnyCancellable?
    @Published private var brushesSettings: [BrushType: [BrushSetting: any BrushSettingResult]]
}

class BrushSettingsStore {
    
}
