import Foundation
func eligible(_ count: Int, _ duplicate: Bool = false, _ root: Bool = true, _ hints: Bool = true) -> Bool {
    MyWaveTabPolicy.canAppend(count: count, containsMyWave: duplicate, isRootRoute: root, hasHomeAndSearch: hints)
}
precondition(eligible(2)); precondition(eligible(3)); precondition(eligible(4))
precondition(!eligible(0)); precondition(!eligible(1)); precondition(!eligible(5)); precondition(!eligible(6))
precondition(!eligible(3, true)); precondition(!eligible(3, false, false)); precondition(!eligible(3, false, true, false))
precondition(MyWaveTabPolicy.hasHomeAndSearch(["Главная", "Поиск", "Медиатека"]))
precondition(MyWaveTabPolicy.hasHomeAndSearch(["Spotify.HomeViewController", "Spotify.SearchViewController"]))
precondition(!MyWaveTabPolicy.hasHomeAndSearch(["Settings", "Library"]))
precondition(!MyWaveTabPolicy.hasHomeAndSearch(["Home", "Library"]))
print("14 tab-policy assertions passed")
