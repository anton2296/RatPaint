import SwiftUI

struct MainView: View {
    @StateObject var vm: MainViewModel

    var body: some View {
        ZStack {
            #if targetEnvironment(simulator)
                EmptyView()
            #else
            GeometryReader { geometry in
                HolstView(pictureManager: self.vm.pictureManager,
                          layerBlander: self.vm.layerBlander,
                          transformation: self.$vm.transformation)
                .gesture(HolstGesture(
                    transformation: self.$vm.transformation,
                    drawState: self.$vm.drawState
                ))
                .onChange(of: geometry.size) { oldValue, newValue in
                    self.vm.viewSizeIsChange(
                        newViewSize: newValue,
                        oldViewSIze: oldValue
                    )
                }
                .onAppear {
                    self.vm.viewOnAppear(with: geometry.size)
                }
            }
            #endif
        }
        .ignoresSafeArea()
        .overlay(alignment: .trailing) {
            let width: CGFloat = 50
            let padding: CGFloat = 10
            LayersCollectionView(
                pictureManager: self.vm.pictureManager,
                itemSize: CGSize(width: width, height: width),
                padding: padding
            )
            .animation(
                .default,
                value: self.vm.pictureManager.picture.drawLayers.count
            )
            .frame(width: width + padding*2,
                   height: min(
                    UIScreen.main.bounds.height-40,
                    300
                   )
            )
            .safeAreaPadding(0)
        }
        .overlay(alignment: .bottomLeading) {
            VStack {
                Spacer()
                BrushesView(brushManager: self.vm.brushManager)
                Spacer()
                ColorPicker(selection: self.$vm.selectedColor) {}
                    .labelsHidden()
                    .padding()
            }
        }
    }
}
