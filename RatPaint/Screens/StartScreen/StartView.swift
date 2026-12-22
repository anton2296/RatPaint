import SwiftUI
import PhotosUI

struct StartView: View {
    var selectPictureHandler: (Picture) -> Void

    var body: some View {
        VStack {
            Spacer()
            HStack {
                Button {
                    self.isShowPictureCreate = true
                } label: {
                    Text("Create new picture").padding(.horizontal)
                }
                .buttonStyle(.borderedProminent)
                .popover(
                    isPresented: $isShowPictureCreate,
                    attachmentAnchor: .point(.top)
                ) {
                    CreatePictureView(vm: createPictureVM,
                                      createHandle: { size in
                        self.selectPictureHandler(Picture(
                            name: "new picture",
                            pixelSize: size)
                        )
                    })
                    .presentationCompactAdaptation(.popover)
                }
                .padding()
            }
        }
    }

    @State private var isShowPictureCreate = false
    private let createPictureVM = CreatePictureVM()
}

#Preview {
    StartView(selectPictureHandler: { _ in })
}
