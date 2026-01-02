// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "forge-std/console.sol";
import "../src/MyNFT.sol";
import "../src/NFTMarketV1.sol";
import "../src/NFTMarketV2.sol";
import "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";

contract NFTMarketTest is Test {
    MyNFT public nft;
    NFTMarketV1 public marketV1Implementation;
    NFTMarketV1 public marketV1;
    NFTMarketV2 public marketV2Implementation;
    NFTMarketV2 public marketV2;
    
    ERC1967Proxy public nftProxy;
    ERC1967Proxy public marketProxy;

    address public owner = address(this);
    
    uint256 public sellerPrivateKey = 0xA11CE;
    uint256 public buyerPrivateKey = 0xB0B;
    
    address public seller;
    address public buyer;

    uint256 constant NFT_PRICE = 1 ether;

    function setUp() public {
        // Generate addresses from private keys
        seller = vm.addr(sellerPrivateKey);
        buyer = vm.addr(buyerPrivateKey);

        // Deploy and initialize NFT contract with proxy
        MyNFT nftImplementation = new MyNFT();
        nftProxy = new ERC1967Proxy(
            address(nftImplementation),
            abi.encodeWithSelector(MyNFT.initialize.selector, "TestNFT", "TNFT")
        );
        nft = MyNFT(address(nftProxy));

        // Deploy and initialize Market V1 with proxy
        marketV1Implementation = new NFTMarketV1();
        marketProxy = new ERC1967Proxy(
            address(marketV1Implementation),
            abi.encodeWithSelector(NFTMarketV1.initialize.selector, address(nft))
        );
        marketV1 = NFTMarketV1(payable(address(marketProxy)));

        // Mint NFTs to seller
        nft.mint(seller);  // tokenId 0
        nft.mint(seller);  // tokenId 1
        nft.mint(seller);  // tokenId 2

        // Give buyer some ETH
        vm.deal(buyer, 10 ether);
    }

    // ============ V1 Tests ============

    function testListNFT() public {
        vm.startPrank(seller);
        nft.approve(address(marketV1), 0);
        marketV1.listNFT(0, NFT_PRICE);
        vm.stopPrank();

        (address listedSeller, uint256 price, bool isListed) = marketV1.getListing(0);
        assertEq(listedSeller, seller);
        assertEq(price, NFT_PRICE);
        assertTrue(isListed);
    }

    function testDelistNFT() public {
        vm.startPrank(seller);
        nft.approve(address(marketV1), 0);
        marketV1.listNFT(0, NFT_PRICE);
        marketV1.delistNFT(0);
        vm.stopPrank();

        (, , bool isListed) = marketV1.getListing(0);
        assertFalse(isListed);
    }

    function testUpdatePrice() public {
        vm.startPrank(seller);
        nft.approve(address(marketV1), 0);
        marketV1.listNFT(0, NFT_PRICE);
        
        uint256 newPrice = 2 ether;
        marketV1.updatePrice(0, newPrice);
        vm.stopPrank();

        (, uint256 price, ) = marketV1.getListing(0);
        assertEq(price, newPrice);
    }

    function testBuyNFT() public {
        // Seller lists NFT
        vm.startPrank(seller);
        nft.approve(address(marketV1), 0);
        marketV1.listNFT(0, NFT_PRICE);
        vm.stopPrank();

        // Record initial balances
        uint256 sellerBalanceBefore = seller.balance;

        // Buyer purchases NFT
        vm.prank(buyer);
        marketV1.buyNFT{value: NFT_PRICE}(0);

        // Verify NFT ownership transfer
        assertEq(nft.ownerOf(0), buyer);

        // Verify payment transfer
        assertEq(seller.balance, sellerBalanceBefore + NFT_PRICE);

        // Verify listing is removed
        (, , bool isListed) = marketV1.getListing(0);
        assertFalse(isListed);
    }

    function test_RevertWhen_ListWithoutApproval() public {
        vm.prank(seller);
        vm.expectRevert("Market not approved");
        marketV1.listNFT(0, NFT_PRICE);
    }

    function test_RevertWhen_BuyUnlistedNFT() public {
        vm.prank(buyer);
        vm.expectRevert("NFT not listed");
        marketV1.buyNFT{value: NFT_PRICE}(0);
    }

    function test_RevertWhen_BuyWithInsufficientPayment() public {
        vm.startPrank(seller);
        nft.approve(address(marketV1), 0);
        marketV1.listNFT(0, NFT_PRICE);
        vm.stopPrank();

        vm.prank(buyer);
        vm.expectRevert("Insufficient payment");
        marketV1.buyNFT{value: 0.5 ether}(0);
    }

    // ============ Upgrade Tests ============

    function testUpgradeToV2() public {
        // List an NFT in V1
        vm.startPrank(seller);
        nft.approve(address(marketV1), 0);
        marketV1.listNFT(0, NFT_PRICE);
        vm.stopPrank();

        // Record state before upgrade
        (address sellerBefore, uint256 priceBefore, bool isListedBefore) = marketV1.getListing(0);
        string memory versionBefore = marketV1.version();

        // Upgrade to V2
        marketV2Implementation = new NFTMarketV2();
        vm.prank(owner);
        marketV1.upgradeToAndCall(
            address(marketV2Implementation),
            abi.encodeWithSelector(NFTMarketV2.initializeV2.selector)
        );

        // Cast to V2 interface
        marketV2 = NFTMarketV2(payable(address(marketProxy)));

        // Verify state preservation
        (address sellerAfter, uint256 priceAfter, bool isListedAfter) = marketV2.getListing(0);
        assertEq(sellerAfter, sellerBefore, "Seller changed after upgrade");
        assertEq(priceAfter, priceBefore, "Price changed after upgrade");
        assertEq(isListedAfter, isListedBefore, "Listing status changed after upgrade");

        // Verify version updated
        string memory versionAfter = marketV2.version();
        assertEq(versionBefore, "1.0.0");
        assertEq(versionAfter, "2.0.0");

        // Verify V1 functions still work
        vm.prank(buyer);
        marketV2.buyNFT{value: NFT_PRICE}(0);
        assertEq(nft.ownerOf(0), buyer);
    }

    function testV2ListingsPreservedAfterUpgrade() public {
        // Create multiple listings in V1
        vm.startPrank(seller);
        nft.approve(address(marketV1), 0);
        nft.approve(address(marketV1), 1);
        marketV1.listNFT(0, 1 ether);
        marketV1.listNFT(1, 2 ether);
        vm.stopPrank();

        // Upgrade to V2
        marketV2Implementation = new NFTMarketV2();
        vm.prank(owner);
        marketV1.upgradeToAndCall(
            address(marketV2Implementation),
            abi.encodeWithSelector(NFTMarketV2.initializeV2.selector)
        );
        marketV2 = NFTMarketV2(payable(address(marketProxy)));

        // Verify all listings preserved
        (, uint256 price0, bool isListed0) = marketV2.getListing(0);
        (, uint256 price1, bool isListed1) = marketV2.getListing(1);
        
        assertEq(price0, 1 ether);
        assertEq(price1, 2 ether);
        assertTrue(isListed0);
        assertTrue(isListed1);
    }

    // ============ V2 Signature Tests ============

    function testListNFTWithPermit() public {
        // Upgrade to V2 first
        marketV2Implementation = new NFTMarketV2();
        vm.prank(owner);
        marketV1.upgradeToAndCall(
            address(marketV2Implementation),
            abi.encodeWithSelector(NFTMarketV2.initializeV2.selector)
        );
        marketV2 = NFTMarketV2(payable(address(marketProxy)));

        // Seller approves market once with setApprovalForAll
        vm.prank(seller);
        nft.setApprovalForAll(address(marketV2), true);

        // Prepare signature data
        uint256 tokenId = 1;
        uint256 price = NFT_PRICE;
        uint256 deadline = block.timestamp + 1 hours;
        uint256 nonce = marketV2.nonces(seller);

        // Generate signature
        bytes32 hash = marketV2.getListingHash(tokenId, price, nonce, deadline);
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(sellerPrivateKey, hash);

        // List using signature (anyone can call this)
        vm.prank(buyer); // Different caller
        marketV2.listNFTWithPermit(tokenId, price, deadline, v, r, s);

        // Verify listing
        (address listedSeller, uint256 listedPrice, bool isListed) = marketV2.getListing(tokenId);
        assertEq(listedSeller, seller);
        assertEq(listedPrice, price);
        assertTrue(isListed);
    }

    function testListMultipleNFTsWithPermit() public {
        // Upgrade to V2
        marketV2Implementation = new NFTMarketV2();
        vm.prank(owner);
        marketV1.upgradeToAndCall(
            address(marketV2Implementation),
            abi.encodeWithSelector(NFTMarketV2.initializeV2.selector)
        );
        marketV2 = NFTMarketV2(payable(address(marketProxy)));

        // One-time approval
        vm.prank(seller);
        nft.setApprovalForAll(address(marketV2), true);

        // List multiple NFTs with different prices
        uint256[] memory tokenIds = new uint256[](2);
        uint256[] memory prices = new uint256[](2);
        tokenIds[0] = 1;
        tokenIds[1] = 2;
        prices[0] = 1 ether;
        prices[1] = 2 ether;

        uint256 deadline = block.timestamp + 1 hours;

        for (uint256 i = 0; i < tokenIds.length; i++) {
            uint256 nonce = marketV2.nonces(seller);
            bytes32 hash = marketV2.getListingHash(tokenIds[i], prices[i], nonce, deadline);
            (uint8 v, bytes32 r, bytes32 s) = vm.sign(sellerPrivateKey, hash);
            
            marketV2.listNFTWithPermit(tokenIds[i], prices[i], deadline, v, r, s);
        }

        // Verify all listings
        for (uint256 i = 0; i < tokenIds.length; i++) {
            (, uint256 price, bool isListed) = marketV2.getListing(tokenIds[i]);
            assertEq(price, prices[i]);
            assertTrue(isListed);
        }
    }

    function test_RevertWhen_SignatureExpired() public {
        // Upgrade to V2
        marketV2Implementation = new NFTMarketV2();
        vm.prank(owner);
        marketV1.upgradeToAndCall(
            address(marketV2Implementation),
            abi.encodeWithSelector(NFTMarketV2.initializeV2.selector)
        );
        marketV2 = NFTMarketV2(payable(address(marketProxy)));

        vm.prank(seller);
        nft.setApprovalForAll(address(marketV2), true);

        uint256 deadline = block.timestamp + 1 hours;
        uint256 nonce = marketV2.nonces(seller);
        bytes32 hash = marketV2.getListingHash(1, NFT_PRICE, nonce, deadline);
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(sellerPrivateKey, hash);

        // Fast forward past deadline
        vm.warp(deadline + 1);

        vm.expectRevert("Signature expired");
        marketV2.listNFTWithPermit(1, NFT_PRICE, deadline, v, r, s);
    }

    function test_RevertWhen_InvalidSignature() public {
        // Upgrade to V2
        marketV2Implementation = new NFTMarketV2();
        vm.prank(owner);
        marketV1.upgradeToAndCall(
            address(marketV2Implementation),
            abi.encodeWithSelector(NFTMarketV2.initializeV2.selector)
        );
        marketV2 = NFTMarketV2(payable(address(marketProxy)));

        vm.prank(seller);
        nft.setApprovalForAll(address(marketV2), true);

        uint256 deadline = block.timestamp + 1 hours;
        uint256 nonce = marketV2.nonces(seller);
        bytes32 hash = marketV2.getListingHash(1, NFT_PRICE, nonce, deadline);
        
        // Sign with wrong private key
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(buyerPrivateKey, hash);

        vm.expectRevert("Invalid signature");
        marketV2.listNFTWithPermit(1, NFT_PRICE, deadline, v, r, s);
    }

    function testNonceIncrementsAfterSignature() public {
        // Upgrade to V2
        marketV2Implementation = new NFTMarketV2();
        vm.prank(owner);
        marketV1.upgradeToAndCall(
            address(marketV2Implementation),
            abi.encodeWithSelector(NFTMarketV2.initializeV2.selector)
        );
        marketV2 = NFTMarketV2(payable(address(marketProxy)));

        vm.prank(seller);
        nft.setApprovalForAll(address(marketV2), true);

        uint256 nonceBefore = marketV2.nonces(seller);
        uint256 deadline = block.timestamp + 1 hours;
        
        bytes32 hash = marketV2.getListingHash(1, NFT_PRICE, nonceBefore, deadline);
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(sellerPrivateKey, hash);
        
        marketV2.listNFTWithPermit(1, NFT_PRICE, deadline, v, r, s);

        uint256 nonceAfter = marketV2.nonces(seller);
        assertEq(nonceAfter, nonceBefore + 1);
    }

    function testVersion() public view {
        assertEq(marketV1.version(), "1.0.0");
    }

    function testVersionAfterUpgrade() public {
        marketV2Implementation = new NFTMarketV2();
        vm.prank(owner);
        marketV1.upgradeToAndCall(
            address(marketV2Implementation),
            abi.encodeWithSelector(NFTMarketV2.initializeV2.selector)
        );
        marketV2 = NFTMarketV2(payable(address(marketProxy)));

        assertEq(marketV2.version(), "2.0.0");
    }
}
