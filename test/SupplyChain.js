const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("SupplyChain", function () {
  let supplyChain;
  let owner;
  let manufacturer;
  let distributor;
  let inspector;

  beforeEach(async function () {
    [owner, manufacturer, distributor, inspector] = await ethers.getSigners();
    const SupplyChain = await ethers.getContractFactory("SupplyChain");
    supplyChain = await SupplyChain.deploy();
    await supplyChain.deployed();
  });

  it("Should create a product", async function () {
    await supplyChain.connect(manufacturer).createProduct(
      "iPhone 15",
      "Latest iPhone model",
      "Apple Inc.",
      "Cupertino, CA"
    );
    
    const product = await supplyChain.getProduct(0);
    expect(product.name).to.equal("iPhone 15");
    expect(product.manufacturer).to.equal("Apple Inc.");
    expect(product.currentOwner).to.equal(manufacturer.address);
  });

  it("Should transfer product", async function () {
    await supplyChain.connect(manufacturer).createProduct(
      "iPhone 15",
      "Latest iPhone model",
      "Apple Inc.",
      "Cupertino, CA"
    );
    
    await supplyChain.connect(manufacturer).transferProduct(
      0,
      distributor.address,
      "New York, NY",
      "Shipped to distributor"
    );
    
    const product = await supplyChain.getProduct(0);
    expect(product.currentOwner).to.equal(distributor.address);
    expect(product.location).to.equal("New York, NY");
  });

  it("Should perform quality check", async function () {
    await supplyChain.connect(manufacturer).createProduct(
      "iPhone 15",
      "Latest iPhone model",
      "Apple Inc.",
      "Cupertino, CA"
    );
    
    await supplyChain.authorizeInspector(inspector.address);
    await supplyChain.connect(inspector).performQualityCheck(
      0,
      true,
      "Product passed all quality tests"
    );
    
    const qualityChecks = await supplyChain.getQualityChecks(0);
    expect(qualityChecks.length).to.equal(1);
    expect(qualityChecks[0].passed).to.be.true;
  });

  it("Should verify product authenticity", async function () {
    await supplyChain.connect(manufacturer).createProduct(
      "iPhone 15",
      "Latest iPhone model",
      "Apple Inc.",
      "Cupertino, CA"
    );
    
    const verification = await supplyChain.verifyProductAuthenticity(0);
    expect(verification.isAuthentic).to.be.true;
    expect(verification.manufacturer).to.equal("Apple Inc.");
  });

  it("Should prevent unauthorized quality checks", async function () {
    await supplyChain.connect(manufacturer).createProduct(
      "iPhone 15",
      "Latest iPhone model",
      "Apple Inc.",
      "Cupertino, CA"
    );
    
    await expect(supplyChain.connect(inspector).performQualityCheck(
      0,
      true,
      "Product passed all quality tests"
    )).to.be.revertedWith("Not authorized inspector");
  });
});
