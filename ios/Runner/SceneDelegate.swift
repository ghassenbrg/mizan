import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
    private let shield = UIView()
    override func sceneWillResignActive(_ scene: UIScene) {
        super.sceneWillResignActive(scene)
        if let window = (scene as? UIWindowScene)?.windows.first(where: { $0.isKeyWindow }) {
            shield.frame = window.bounds
            shield.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            shield.backgroundColor = UIColor(red: 0, green: 0.39, blue: 0.26, alpha: 1)
            window.addSubview(shield)
        }
    }
    override func sceneDidBecomeActive(_ scene: UIScene) {
        super.sceneDidBecomeActive(scene)
        shield.removeFromSuperview()
    }
}
