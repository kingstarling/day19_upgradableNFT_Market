// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import "@openzeppelin/contracts/token/ERC721/IERC721.sol";

/**
 * @title NFTMarketV1
 * @dev First version of upgradeable NFT marketplace using UUPS pattern
 * 
 * Features:
 * - List NFT for sale
 * - Delist NFT
 * - Buy NFT
 * - Update NFT price
 */
contract NFTMarketV1 is 
    Initializable, 
    OwnableUpgradeable, 
    UUPSUpgradeable 
{
    // NFT contract address
    IERC721 public nftContract;

    // Listing structure
    struct Listing {
        address seller;
        uint256 price;
        bool isListed;
    }

    // tokenId => Listing
    mapping(uint256 => Listing) public listings;

    // Events
    event NFTListed(uint256 indexed tokenId, address indexed seller, uint256 price);
    event NFTDelisted(uint256 indexed tokenId, address indexed seller);
    event NFTPurchased(
        uint256 indexed tokenId,
        address indexed seller,
        address indexed buyer,
        uint256 price
    );
    event PriceUpdated(uint256 indexed tokenId, uint256 oldPrice, uint256 newPrice);

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }

    /**
     * @dev Initialize the contract
     * @param _nftContract Address of the NFT contract
     */
    function initialize(address _nftContract) public initializer {
        __Ownable_init(msg.sender);
        
        require(_nftContract != address(0), "Invalid NFT contract");
        nftContract = IERC721(_nftContract);
    }

    /**
     * @dev List an NFT for sale
     * @param tokenId The ID of the NFT to list
     * @param price The listing price in wei
     */
    function listNFT(uint256 tokenId, uint256 price) external {
        require(price > 0, "Price must be greater than 0");
        require(nftContract.ownerOf(tokenId) == msg.sender, "Not NFT owner");
        require(
            nftContract.getApproved(tokenId) == address(this) || 
            nftContract.isApprovedForAll(msg.sender, address(this)),
            "Market not approved"
        );

        listings[tokenId] = Listing({
            seller: msg.sender,
            price: price,
            isListed: true
        });

        emit NFTListed(tokenId, msg.sender, price);
    }

    /**
     * @dev Delist an NFT from sale
     * @param tokenId The ID of the NFT to delist
     */
    function delistNFT(uint256 tokenId) external {
        Listing storage listing = listings[tokenId];
        require(listing.isListed, "NFT not listed");
        require(listing.seller == msg.sender, "Not the seller");

        listing.isListed = false;

        emit NFTDelisted(tokenId, msg.sender);
    }

    /**
     * @dev Update the price of a listed NFT
     * @param tokenId The ID of the NFT
     * @param newPrice The new price
     */
    function updatePrice(uint256 tokenId, uint256 newPrice) external {
        Listing storage listing = listings[tokenId];
        require(listing.isListed, "NFT not listed");
        require(listing.seller == msg.sender, "Not the seller");
        require(newPrice > 0, "Price must be greater than 0");

        uint256 oldPrice = listing.price;
        listing.price = newPrice;

        emit PriceUpdated(tokenId, oldPrice, newPrice);
    }

    /**
     * @dev Buy a listed NFT
     * @param tokenId The ID of the NFT to buy
     */
    function buyNFT(uint256 tokenId) external payable {
        Listing storage listing = listings[tokenId];
        require(listing.isListed, "NFT not listed");
        require(msg.value >= listing.price, "Insufficient payment");

        address seller = listing.seller;
        uint256 price = listing.price;

        // Mark as unlisted
        listing.isListed = false;

        // Transfer NFT to buyer
        nftContract.transferFrom(seller, msg.sender, tokenId);

        // Transfer payment to seller
        (bool success, ) = payable(seller).call{value: price}("");
        require(success, "Payment transfer failed");

        // Refund excess payment
        if (msg.value > price) {
            (bool refundSuccess, ) = payable(msg.sender).call{value: msg.value - price}("");
            require(refundSuccess, "Refund failed");
        }

        emit NFTPurchased(tokenId, seller, msg.sender, price);
    }

    /**
     * @dev Get listing details
     */
    function getListing(uint256 tokenId) external view returns (
        address seller,
        uint256 price,
        bool isListed
    ) {
        Listing memory listing = listings[tokenId];
        return (listing.seller, listing.price, listing.isListed);
    }

    /**
     * @dev Required by UUPS pattern - only owner can upgrade
     */
    function _authorizeUpgrade(address newImplementation) internal override onlyOwner {}

    /**
     * @dev Get contract version
     */
    function version() external pure virtual returns (string memory) {
        return "1.0.0";
    }
}
