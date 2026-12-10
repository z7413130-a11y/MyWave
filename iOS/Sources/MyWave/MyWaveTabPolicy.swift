import Foundation

// A normal iPhone tab bar has room for five destinations. Never replace a
// host destination or cause UIKit to move it to the More screen.
enum MyWaveTabPolicy {
    static func canAppend(count: Int, containsMyWave: Bool, isRootRoute: Bool, hasHomeAndSearch: Bool) -> Bool {
        return isRootRoute && hasHomeAndSearch && !containsMyWave && (2...4).contains(count)
    }

    static func hasHomeAndSearch(_ hints: [String]) -> Bool {
        let values = hints.map { $0.lowercased() }
        let home = ["home", "главная", "главное", "inicio", "accueil", "startseite", "hem", "ホーム", "首页"]
        let search = ["search", "поиск", "buscar", "rechercher", "suche", "sök", "検索", "搜索"]
        return values.contains { value in home.contains(where: { value.contains($0) }) }
            && values.contains { value in search.contains(where: { value.contains($0) }) }
    }
}
