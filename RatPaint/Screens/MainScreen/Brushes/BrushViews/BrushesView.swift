import SwiftUI


import Combine

struct BrusheCellView: View {
    var body: some View {
        
    }
    
    final class ViewModel: ObservableObject {
        var brushManager: BrushManager
        var preview: Image?
        let viewSize: CGSize = .init(width: 400, height: 400)
        
        init(brushManager: BrushManager) {
            self.brushManager = brushManager
        }

        private func subscribeToBrushManager() {
            self.subscriptionToBrushManager = self.brushManager.$drawer.sink { value in
                
            }
        }

        private func drawPreview(drawer: Drawer) {
            let texture = MetalUtils.shared.makeEmpty2DTexture(
                with: viewSize,
                pixelFormat: drawer.pixelFormat)
            drawer.draw(on: texture, from: [])
        }

        private var subscriptionToBrushManager: AnyCancellable?
        private let points: [SIMD2<Float>] = []
    }
}


struct BrushesView: View {
    @ObservedObject var brushManager: BrushManager

    var body: some View {
        ScrollView {
            LazyVStack {
                ForEach(BrushType.allCases) { brushType in
                    Button {
                        self.isTappedBrush = brushType
                    } label: {
                        Text(brushType.rawValue)
                    }
                    .popover(
                        isPresented: Binding(
                            get: {
                                self.isTappedBrush == brushType
                            },
                            set: { value, transaction in
                                if !value {
                                    self.isTappedBrush = nil
                                }
                            }),
                        attachmentAnchor: .point(.trailing)
                    ) {
                        BrushSettingView(
                            models: brushType.settings,
                            settings: Binding(
                                get: {
                                    self.brushManager.getBrushSetting(from: brushType)
                                }, set: { value, _ in
                                    self.brushManager.setBrushSetting(
                                        from: brushType,
                                        newValue: value
                                    )
                                }
                            )
                        )
                        .presentationCompactAdaptation(.popover)
                    }
                }
            }
        }
        .frame(
            minWidth: 100,
            maxWidth: 130,
            minHeight: 100,
            maxHeight: 400
        )
        .background(
            .ultraThinMaterial.opacity(0.5),
            in: RoundedRectangle(cornerRadius: 10)
        )
    }

    @State private var isTappedBrush: BrushType?
}
