import SwiftUI
import Combine

enum Field: Int, CaseIterable, Hashable {
    case width = 0
    case height
}

struct CreatePictureView: View {
    @StateObject var vm: CreatePictureVM
    let createHandle: (_ size: CGSize) -> Void

    private var colums: [GridItem] {
        if UIDevice.current.userInterfaceIdiom == .pad {
            return [GridItem(.flexible())]
        }
        return UIDevice.current.orientation.isPortrait ?
        [GridItem(.flexible())] :
        [GridItem(.adaptive(minimum: 200)), GridItem(.adaptive(minimum: 300))]
        
    }

    var body: some View {
        LazyVGrid(
            columns: colums,
            alignment: .center,
            spacing: 0
        ) {
            PreviewPictureSizeView(
                width: self.vm.width,
                height: self.vm.height,
                size: CGSize(
                    width: min(
                        UIScreen.main.bounds.height/2-20,
                        200
                    ),
                    height: min(
                        UIScreen.main.bounds.height/2-20,
                        200
                    )
                )
            )
            VStack(alignment: .center) {
                HStack(alignment: .center) {
                    Spacer()
                    TextField(
                        "Width",
                        value: self.$vm.width,
                        format: .number,
                    )
                    .focused($focusedField, equals: .width)
                    .submitLabel(.done)
                    .multilineTextAlignment(.center)
                    .keyboardType(.numberPad)
                    .frame(width: 80)
                    .padding(5)
                    .background(
                        .thickMaterial,
                        in: RoundedRectangle(cornerRadius: 10)
                    )
                    .padding(.trailing, 7)
                    Button("",
                           systemImage: "arrow.2.squarepath",
                           role: .none) {
                        self.vm.swapDimensions()
                    }
                    TextField(
                        "Height",
                        value: self.$vm.height,
                        format: .number,
                    )
                    .focused($focusedField, equals: .height)
                    .submitLabel(.done)
                    .multilineTextAlignment(.center)
                    .keyboardType(.numberPad)
                    .frame(width: 80)
                    .padding(5)
                    .background(
                        .thickMaterial,
                        in: RoundedRectangle(cornerRadius: 10)
                    )
                    Spacer()
                }
                .padding()
                if UIDevice.current.userInterfaceIdiom == .pad {
                    Button {
                        createButtonTap()
                    } label: {
                        Text("Create").padding(.horizontal)
                    }
                    .buttonStyle(.borderedProminent)
                }
                HStack(alignment: .center) {
                    switch self.vm.validateResult {
                    case .failure(let error):
                        Spacer()
                        Text(error.text)
                            .multilineTextAlignment(.center)
                            .foregroundColor(.red)
                        Spacer()
                    case .success, .none:
                        Spacer()
                    }
                }
            }
        }
        .frame(
            minWidth: 500,
            idealWidth: 500,
            minHeight: 500,
            idealHeight: 500,
            alignment: .center
        )
        .toolbar {
            if UIDevice.current.userInterfaceIdiom == .phone {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button(action: moveToPreviousField) {
                        Image(systemName: "chevron.left")
                    }
                    .disabled(focusedField?.rawValue == 0)
                    
                    Button(action: moveToNextField) {
                        Image(systemName: "chevron.right")
                    }
                    .disabled(focusedField?.rawValue == Field.allCases.count-1)
                    
                    Button("Create") {
                        createButtonTap()
                    }
                    .disabled(self.vm.validateResult?.isError ?? true)
                }
            }
        }
        .onAppear {
            if UIDevice.current.userInterfaceIdiom == .phone {
                focusedField = .width
            }
        }
        .animation(.default, value: self.vm.validateResult)
        .safeAreaPadding(.bottom)
    }

    private func createButtonTap() {
        switch self.vm.validateResult {
        case .success(let size): self.createHandle(size)
        default: break
        }
    }
    // Логика перехода вперед
    private func moveToNextField() {
        guard let currentField = focusedField else { return }
        let nextRawValue = currentField.rawValue + 1
        focusedField = Field(rawValue: nextRawValue) // Если nil, клавиатура закроется
    }

    // Логика перехода назад
    private func moveToPreviousField() {
        guard let currentField = focusedField else { return }
        let previousRawValue = currentField.rawValue - 1
        if let previousField = Field(rawValue: previousRawValue) {
            focusedField = previousField
        }
    }

    @FocusState private var focusedField: Field?
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
}

#Preview {
    CreatePictureView(vm: CreatePictureVM(), createHandle: { _ in })
}
