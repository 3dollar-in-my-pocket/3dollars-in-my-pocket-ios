import UIKit
import Combine

open class BaseCollectionViewCell: UICollectionViewCell {
    public var cancellables = Set<AnyCancellable>()
    
    public override init(frame: CGRect) {
        super.init(frame: frame)
        
        self.setup()
        self.bindConstraints()
    }
    
    public required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    open override func prepareForReuse() {
        super.prepareForReuse()
        
        cancellables = Set<AnyCancellable>()
    }

    open func setup() { }

    open func bindConstraints() { }
}
