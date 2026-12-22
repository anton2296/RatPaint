extension Equatable {
    func isEqual(to other: Any) -> Bool {
        guard let otherWithSameType = other as? Self else { return false }
        
        return self == otherWithSameType
    }
}
