import UIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool { true }
}

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        var sensors = Sensors()
        #if DEBUG
        sensors = Debug.sensors() ?? sensors
        Debug.prepare()
        #endif
        scene.sizeRestrictions?.minimumSize = CGSize(width: 570, height: 320)
        let window = GameWindow(windowScene: scene)
        let game = Game(progress: Progress(playable: { Levels.isPlayable($0, on: sensors) }), sensors: sensors)
        window.rootViewController = game
        if options.shortcutItem?.type == AppShortcut.button { game.pressedOnIcon() }
        window.makeKeyAndVisible()
        self.window = window
    }

    func windowScene(_ scene: UIWindowScene, performActionFor item: UIApplicationShortcutItem, completionHandler: @escaping (Bool) -> Void) {
        let isOurs = item.type == AppShortcut.button
        if isOurs { (window?.rootViewController as? Game)?.pressedOnIcon() }
        completionHandler(isOurs)
    }
}
