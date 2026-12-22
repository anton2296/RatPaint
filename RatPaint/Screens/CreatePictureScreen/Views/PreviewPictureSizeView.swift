import SwiftUI

struct PreviewPictureSizeView: View {
    var width: Double?
    var height: Double?
    var size: CGSize

    var body: some View {
        VStack {
            if let width = width,
               let height = height {
                let rectSize = calculateRectSize(
                    viewSize: size,
                    pictureSize: CGSize(width: width, height: height)
                )
                Spacer()
                HStack(alignment: .center) {
                    Spacer()
                    RoundedRectangle(
                        cornerSize: CGSize(
                            width: rectSize.width/15,
                            height: rectSize.height/15
                        )
                    )
                    .stroke(lineWidth: 4)
                    .frame(width: rectSize.width,
                           height: rectSize.height,
                           alignment: .center)
                    .animation(.default, value: width)
                    .animation(.default, value: height)
                    Spacer()
                }
                Spacer()
            } else {
                HStack {
                    Spacer()
                    Text("?")
                        .fontWeight(.light)
                        .font(.system(
                            size: min(
                                size.width,
                                size.height
                            )
                        ))
                        .accentColor(.secondary)
                    Spacer()
                }
            }
        }
        .padding(min(
            size.width/10,
            size.height/10
        ))
        .frame(width: size.width,
               height: size.height,
               alignment: .center)
        .background(
            .regularMaterial,
            in: RoundedRectangle(cornerRadius: min(
                size.width/10,
                size.height/10
            ))
        )
    }

    private func calculateRectSize(
        viewSize: CGSize,
        pictureSize: CGSize
    ) -> CGSize {
        let pictureAspect = pictureSize.width/pictureSize.height
        let viewAspect = viewSize.width/viewSize.height
        let rectSize: CGSize
        if pictureAspect > viewAspect {
            rectSize = CGSize(
                width: viewSize.width,
                height: viewSize.width / pictureAspect
            ) * 0.8
        } else {
            rectSize = CGSize(
                width: viewSize.height * pictureAspect,
                height: viewSize.height
            ) * 0.8
        }
        if rectSize.width > rectSize.height * 10 {
            return CGSize(width: rectSize.width, height: 4)
        } else if rectSize.width * 10 < rectSize.height {
            return CGSize(width: 4, height: rectSize.height)
        }
        return rectSize
    }
}
