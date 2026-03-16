import Foundation

@Observable
final class DuaAssistantViewModel {
    var duas: [Dua] = []
    var searchText = ""
    var selectedCategory = "All"
}
