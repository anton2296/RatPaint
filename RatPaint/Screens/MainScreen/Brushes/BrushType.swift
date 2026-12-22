enum BrushType: String, CaseIterable, Identifiable {
    var id: String { self.rawValue }

    case airbrush
    case pan
}

extension BrushType {
    var settingkeys: [BrushSetting] {
        switch self {
        case .airbrush: [.thickness, .transparency]
        case .pan: [.thickness]
        }
    }
    
    var settings: [BrushSetting: BrushSettingType] {
        switch self {
        case .airbrush: [
            .thickness: .slider(SliderSetting.Model(
                name: "thickness",
                minValue: 1,
                maxValue: 400,
                step: 10)),
            .transparency: .slider(SliderSetting.Model(
                name: "transparency",
                minValue: 0.1,
                maxValue: 2,
                step: 0.1)),
        ]
        case .pan:
            [.thickness: .slider(SliderSetting.Model(
                name: "thickness",
                minValue: 1,
                maxValue: 400,
                step: 1))
            ]
        }
    }
}
