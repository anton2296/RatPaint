import SwiftUI
import Combine

struct BrushSettingView: View {
    var models: [BrushSetting: BrushSettingType]
    @Binding var settings: [BrushSetting: any BrushSettingResult]
    
    var body: some View {
        VStack {
            ForEach(Array(self.models.keys.sorted(by: { $0.rawValue < $1.rawValue })), id: \.self) { key in
                if let model = self.models[key] {
                    switch model {
                    case .slider(let sliderModel):
                        SliderSetting.SettingView(
                            model: sliderModel,
                            result: Binding(get: {
                                self.settings[key] as? Float ?? sliderModel.minValue
                            }, set: { result in
                                self.settings[key] = result
                            })
                        )
                    }
                }
            }
        }
        .frame(minWidth: 200,
               idealWidth: 400,
               maxWidth: 400,
               minHeight: 100,
               idealHeight: 100,
               maxHeight: 800,
               alignment: .center)
    }
}

enum SliderSetting {
    struct Model: BrushType.Setting {
        let name: String
        let minValue: Float
        let maxValue: Float
        let step: Float

        var valueRange: ClosedRange<Float> {
            self.minValue...self.maxValue
        }
    }

    struct SettingView: View {
        let model: Model
        @Binding var result: Float
        
        var body: some View {
            HStack{
                Text(model.name)
                    .font(.footnote)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .frame(width: 100)
                Slider(value: $result,
                       in: model.valueRange,
                       label: {
                    // Text(model.name)
                })
            }.padding()
        }
    }
}
