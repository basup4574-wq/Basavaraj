// SPDX-License-Identifier: MIT
pragma solidity ^0.8.17;

contract SupplyChain {
    address public owner;
    uint256 public productId;
    
    enum ProductStatus { Created, InTransit, Delivered, Recalled }
    
    struct Product {
        uint256 id;
        string name;
        string description;
        string manufacturer;
        uint256 createdAt;
        ProductStatus status;
        address currentOwner;
        string location;
    }
    
    struct Transfer {
        uint256 productId;
        address from;
        address to;
        string location;
        uint256 timestamp;
        string notes;
    }
    
    struct QualityCheck {
        uint256 productId;
        address inspector;
        bool passed;
        string notes;
        uint256 timestamp;
    }
    
    mapping(uint256 => Product) public products;
    mapping(uint256 => Transfer[]) public productTransfers;
    mapping(uint256 => QualityCheck[]) public qualityChecks;
    mapping(address => bool) public authorizedInspectors;
    mapping(address => uint256[]) public ownedProducts;
    
    event ProductCreated(uint256 indexed productId, string name, address manufacturer);
    event ProductTransferred(uint256 indexed productId, address from, address to, string location);
    event QualityChecked(uint256 indexed productId, address inspector, bool passed);
    event ProductStatusUpdated(uint256 indexed productId, ProductStatus status);
    
    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner");
        _;
    }
    
    modifier onlyInspector() {
        require(authorizedInspectors[msg.sender], "Not authorized inspector");
        _;
    }
    
    modifier productExists(uint256 _productId) {
        require(products[_productId].id != 0, "Product does not exist");
        _;
    }
    
    constructor() {
        owner = msg.sender;
    }
    
    function createProduct(
        string memory _name,
        string memory _description,
        string memory _manufacturer,
        string memory _location
    ) external returns (uint256) {
        products[productId] = Product({
            id: productId,
            name: _name,
            description: _description,
            manufacturer: _manufacturer,
            createdAt: block.timestamp,
            status: ProductStatus.Created,
            currentOwner: msg.sender,
            location: _location
        });
        
        ownedProducts[msg.sender].push(productId);
        
        emit ProductCreated(productId, _name, msg.sender);
        return productId++;
    }
    
    function transferProduct(
        uint256 _productId,
        address _to,
        string memory _location,
        string memory _notes
    ) external productExists(_productId) {
        require(products[_productId].currentOwner == msg.sender, "Not current owner");
        require(_to != address(0), "Invalid recipient");
        
        // Remove from current owner's list
        uint256[] storage currentOwnerProducts = ownedProducts[msg.sender];
        for (uint256 i = 0; i < currentOwnerProducts.length; i++) {
            if (currentOwnerProducts[i] == _productId) {
                currentOwnerProducts[i] = currentOwnerProducts[currentOwnerProducts.length - 1];
                currentOwnerProducts.pop();
                break;
            }
        }
        
        // Update product
        products[_productId].currentOwner = _to;
        products[_productId].location = _location;
        products[_productId].status = ProductStatus.InTransit;
        
        // Add to new owner's list
        ownedProducts[_to].push(_productId);
        
        // Record transfer
        productTransfers[_productId].push(Transfer({
            productId: _productId,
            from: msg.sender,
            to: _to,
            location: _location,
            timestamp: block.timestamp,
            notes: _notes
        }));
        
        emit ProductTransferred(_productId, msg.sender, _to, _location);
    }
    
    function updateProductStatus(
        uint256 _productId,
        ProductStatus _status
    ) external productExists(_productId) {
        require(products[_productId].currentOwner == msg.sender, "Not current owner");
        
        products[_productId].status = _status;
        emit ProductStatusUpdated(_productId, _status);
    }
    
    function performQualityCheck(
        uint256 _productId,
        bool _passed,
        string memory _notes
    ) external onlyInspector productExists(_productId) {
        qualityChecks[_productId].push(QualityCheck({
            productId: _productId,
            inspector: msg.sender,
            passed: _passed,
            notes: _notes,
            timestamp: block.timestamp
        }));
        
        emit QualityChecked(_productId, msg.sender, _passed);
    }
    
    function authorizeInspector(address _inspector) external onlyOwner {
        authorizedInspectors[_inspector] = true;
    }
    
    function deauthorizeInspector(address _inspector) external onlyOwner {
        authorizedInspectors[_inspector] = false;
    }
    
    function getProduct(uint256 _productId) external view returns (
        uint256 id,
        string memory name,
        string memory description,
        string memory manufacturer,
        uint256 createdAt,
        ProductStatus status,
        address currentOwner,
        string memory location
    ) {
        require(products[_productId].id != 0, "Product does not exist");
        Product memory product = products[_productId];
        return (
            product.id,
            product.name,
            product.description,
            product.manufacturer,
            product.createdAt,
            product.status,
            product.currentOwner,
            product.location
        );
    }
    
    function getProductTransfers(uint256 _productId) external view returns (Transfer[] memory) {
        return productTransfers[_productId];
    }
    
    function getQualityChecks(uint256 _productId) external view returns (QualityCheck[] memory) {
        return qualityChecks[_productId];
    }
    
    function getOwnedProducts(address _owner) external view returns (uint256[] memory) {
        return ownedProducts[_owner];
    }
    
    function verifyProductAuthenticity(uint256 _productId) external view returns (
        bool isAuthentic,
        string memory manufacturer,
        uint256 transferCount,
        bool hasQualityChecks
    ) {
        require(products[_productId].id != 0, "Product does not exist");
        
        Product memory product = products[_productId];
        isAuthentic = product.id != 0;
        manufacturer = product.manufacturer;
        transferCount = productTransfers[_productId].length;
        hasQualityChecks = qualityChecks[_productId].length > 0;
        
        return (isAuthentic, manufacturer, transferCount, hasQualityChecks);
    }
}
