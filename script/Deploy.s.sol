// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Script.sol";
import "../src/MyNFT.sol";
import "../src/NFTMarketV1.sol";
import "../src/NFTMarketV2.sol";
import "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";

/**
 * @title DeployScript
 * @dev Deploy NFT and NFT Market V1 with proxies
 */
contract DeployScript is Script {
    function run() public {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");

        vm.startBroadcast(deployerPrivateKey);

        // 1. Deploy NFT implementation
        MyNFT nftImplementation = new MyNFT();
        console.log("NFT Implementation deployed at:", address(nftImplementation));

        // 2. Deploy NFT proxy
        ERC1967Proxy nftProxy = new ERC1967Proxy(
            address(nftImplementation),
            abi.encodeWithSelector(
                MyNFT.initialize.selector,
                "UpgradeableNFT",
                "UNFT"
            )
        );
        console.log("NFT Proxy deployed at:", address(nftProxy));

        // 3. Deploy Market V1 implementation
        NFTMarketV1 marketImplementation = new NFTMarketV1();
        console.log("Market V1 Implementation deployed at:", address(marketImplementation));

        // 4. Deploy Market proxy
        ERC1967Proxy marketProxy = new ERC1967Proxy(
            address(marketImplementation),
            abi.encodeWithSelector(
                NFTMarketV1.initialize.selector,
                address(nftProxy)
            )
        );
        console.log("Market Proxy deployed at:", address(marketProxy));

        // 5. Mint some NFTs for testing
        MyNFT nft = MyNFT(address(nftProxy));
        address deployer = vm.addr(deployerPrivateKey);
        
        nft.mint(deployer);
        nft.mint(deployer);
        nft.mint(deployer);
        console.log("Minted 3 NFTs to deployer");

        vm.stopBroadcast();

        console.log("\n=== Deployment Summary ===");
        console.log("NFT Implementation:", address(nftImplementation));
        console.log("NFT Proxy (use this):", address(nftProxy));
        console.log("Market V1 Implementation:", address(marketImplementation));
        console.log("Market Proxy (use this):", address(marketProxy));
    }
}
