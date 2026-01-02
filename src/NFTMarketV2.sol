// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "./NFTMarketV1.sol";
import "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import "@openzeppelin/contracts/utils/cryptography/EIP712.sol";

/**
 * @title NFTMarketV2
 * @dev Second version of NFT marketplace with offline signature listing
 * 
 * New Features:
 * - List NFT using offline signature (EIP-712)
 * - Requires only one-time setApprovalForAll approval
 * - Signature contains: tokenId, price, nonce, deadline
 */
contract NFTMarketV2 is NFTMarketV1, EIP712 {
    using ECDSA for bytes32;

    // Nonces for replay protection
    mapping(address => uint256) public nonces;

    // EIP-712 type hash for listing
    bytes32 private constant LISTING_TYPEHASH = keccak256(
        "ListNFT(uint256 tokenId,uint256 price,uint256 nonce,uint256 deadline)"
    );

    // Events for V2
    event NFTListedWithPermit(
        uint256 indexed tokenId,
        address indexed seller,
        uint256 price
    );

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() EIP712("NFTMarketV2", "2") {
        _disableInitializers();
    }

    /**
     * @dev Initialize V2 (called during upgrade)
     * Note: This doesn't reset existing state, it just initializes new V2 features
     */
    function initializeV2() public reinitializer(2) {
        // Initialize EIP712 domain separator if needed
        // The domain is already set in constructor, so this is mostly a marker
    }

    /**
     * @dev List NFT using offline signature
     * @param tokenId The ID of the NFT to list
     * @param price The listing price
     * @param deadline Signature expiration timestamp
     * @param v ECDSA signature parameter
     * @param r ECDSA signature parameter
     * @param s ECDSA signature parameter
     */
    function listNFTWithPermit(
        uint256 tokenId,
        uint256 price,
        uint256 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) external {
        require(block.timestamp <= deadline, "Signature expired");
        require(price > 0, "Price must be greater than 0");

        // Get the current owner of the NFT
        address owner = nftContract.ownerOf(tokenId);

        // Verify the signature
        bytes32 structHash = keccak256(
            abi.encode(
                LISTING_TYPEHASH,
                tokenId,
                price,
                nonces[owner],
                deadline
            )
        );

        bytes32 hash = _hashTypedDataV4(structHash);
        address signer = hash.recover(v, r, s);

        require(signer == owner, "Invalid signature");
        
        // Check approval
        require(
            nftContract.getApproved(tokenId) == address(this) || 
            nftContract.isApprovedForAll(owner, address(this)),
            "Market not approved"
        );

        // Increment nonce to prevent replay
        nonces[owner]++;

        // Create listing
        listings[tokenId] = Listing({
            seller: owner,
            price: price,
            isListed: true
        });

        emit NFTListedWithPermit(tokenId, owner, price);
        emit NFTListed(tokenId, owner, price);
    }

    /**
     * @dev Get the domain separator for EIP-712
     */
    function getDomainSeparator() external view returns (bytes32) {
        return _domainSeparatorV4();
    }

    /**
     * @dev Get contract version
     */
    function version() external pure override returns (string memory) {
        return "2.0.0";
    }

    /**
     * @dev Generate hash for signing (helper for off-chain)
     * @param tokenId The ID of the NFT
     * @param price The listing price
     * @param nonce Current nonce for the owner
     * @param deadline Signature expiration
     */
    function getListingHash(
        uint256 tokenId,
        uint256 price,
        uint256 nonce,
        uint256 deadline
    ) external view returns (bytes32) {
        bytes32 structHash = keccak256(
            abi.encode(
                LISTING_TYPEHASH,
                tokenId,
                price,
                nonce,
                deadline
            )
        );
        return _hashTypedDataV4(structHash);
    }
}
