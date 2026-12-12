import UIKit

public final class DimManager {
    public static let shared = DimManager()
    
    private let dimView: UIView = {
        let dimView = UIView(frame: .zero)
        dimView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        return dimView
    }()

    public func showDim(targetView: UIView) {
        dimView.frame = targetView.bounds
        targetView.addSubview(dimView)
        
        UIView.animate(withDuration: 0.3) { [weak self] in
            self?.dimView.backgroundColor = DesignSystemAsset.Colors.systemBlack.color.withAlphaComponent(0.8)
        }
    }
    
    public func hideDim() {
        UIView.animate(withDuration: 0.3) { [weak self] in
            self?.dimView.backgroundColor = .clear
        } completion: { [weak self] _ in
            self?.dimView.removeFromSuperview()
        }
    }
}
