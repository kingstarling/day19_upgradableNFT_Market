// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Script.sol";
import "../src/NFTMarketV1.sol";
import "../src/NFTMarketV2.sol";

/**
 * @title UpgradeScript
 * @dev Upgrade Market from V1 to V2
 */
contract UpgradeScript is Script {
    function run() public {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address marketProxyAddress = vm.envAddress("MARKET_PROXY_ADDRESS");

        vm.startBroadcast(deployerPrivateKey);

        // Deploy new V2 implementation
        NFTMarketV2 marketV2Implementation = new NFTMarketV2();
        console.log("Market V2 Implementation deployed at:", address(marketV2Implementation));

        // Upgrade the proxy to V2
        NFTMarketV1 marketProxy = NFTMarketV1(payable(marketProxyAddress));
        marketProxy.upgradeToAndCall(
            address(marketV2Implementation),
            abi.encodeWithSelector(NFTMarketV2.initializeV2.selector)
        );
        console.log("Market upgraded to V2");

        // Verify version
        NFTMarketV2 marketV2 = NFTMarketV2(payable(marketProxyAddress));
        console.log("New version:", marketV2.version());

        vm.stopBroadcast();

        console.log("\n=== Upgrade Summary ===");
        console.log("Market V2 Implementation:", address(marketV2Implementation));
        console.log("Market Proxy (same address):", marketProxyAddress);
    }
}
