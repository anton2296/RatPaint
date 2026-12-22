enum BrushSettingType {
    case slider(SliderSetting.Model)
}

extension BrushType {
    protocol Setting {}
}
