# Upgradeable NFT Market

一个使用 UUPS 代理模式实现的可升级 NFT 市场智能合约系统。

## 📋 项目概述

本项目实现了一个可升级的 NFT 市场，支持从 V1 基础版本升级到 V2 离线签名版本。

### 核心功能

**V1 基础版本**:
- ✅ NFT 上架（listNFT）
- ✅ NFT 下架（delistNFT）
- ✅ 购买 NFT（buyNFT）
- ✅ 更新价格（updatePrice）

**V2 签名版本**:
- ✅ 离线签名上架（listNFTWithPermit）
- ✅ EIP-712 签名验证
- ✅ 一次性 setApprovalForAll 授权
- ✅ 保持 V1 所有功能

## 🏗️ 架构设计

### 代理模式

使用 OpenZeppelin 的 **UUPS (Universal Upgradeable Proxy Standard)** 代理模式：

```
用户交互
    ↓
ERC1967Proxy (代理合约 - 存储数据/转发调用)
    ↓
NFTMarketV1/V2 (逻辑合约 - 实现功能)
```

### 合约结构

```
src/
├── MyNFT.sol              # 可升级的 ERC721 NFT 合约
├── NFTMarketV1.sol        # NFT 市场 V1 - 基础功能
└── NFTMarketV2.sol        # NFT 市场 V2 - 增加离线签名上架
```

## 🚀 快速开始

### 1. 安装依赖

```bash
cd day19P1
forge install
```

### 2. 配置环境变量

创建 `.env` 文件：

```bash
PRIVATE_KEY=your_private_key_here
SEPOLIA_RPC_URL=https://sepolia.infura.io/v3/YOUR_INFURA_KEY
ETHERSCAN_API_KEY=your_etherscan_api_key
```

### 3. 编译合约

```bash
forge build
```

### 4. 运行测试

```bash
# 运行所有测试
forge test

# 查看详细输出
forge test -vvv

# 查看 gas 报告
forge test --gas-report
```

## 📊 测试结果

项目包含全面的测试套件，覆盖：

### V1 功能测试
- ✅ `testListNFT` - NFT 上架
- ✅ `testDelistNFT` - NFT 下架
- ✅ `testUpdatePrice` - 价格更新
- ✅ `testBuyNFT` - NFT 购买
- ✅ `test_RevertWhen_*` - 失败场景测试

### 升级测试
- ✅ `testUpgradeToV2` - 升级到 V2
- ✅ `testV2ListingsPreservedAfterUpgrade` - **状态保持测试**
- ✅ `testVersionAfterUpgrade` - 版本验证

### V2 签名功能测试
- ✅ `testListNFTWithPermit` - 离线签名上架
- ✅ `testListMultipleNFTsWithPermit` - 批量签名上架
- ✅ `test_RevertWhen_SignatureExpired` - 签名过期测试
- ✅ `test_RevertWhen_InvalidSignature` - 无效签名测试
- ✅ `testNonceIncrementsAfterSignature` - Nonce 递增测试

运行测试并查看日志：

```bash
forge test -vv > test-logs.txt
```

## 📡 部署指南

### 本地部署（Anvil）

```bash
# 1. 启动本地节点
anvil

# 2. 部署 V1
forge script script/Deploy.s.sol:DeployScript --rpc-url anvil --broadcast

# 3. 升级到 V2
export MARKET_PROXY_ADDRESS=<proxy_address_from_step2>
forge script script/Upgrade.s.sol:UpgradeScript --rpc-url anvil --broadcast
```

### 测试网部署（Sepolia）

```bash
# 1. 部署 V1
forge script script/Deploy.s.sol:DeployScript \
  --rpc-url $SEPOLIA_RPC_URL \
  --broadcast \
  --verify

# 2. 升级到 V2
export MARKET_PROXY_ADDRESS=<proxy_address>
forge script script/Upgrade.s.sol:UpgradeScript \
  --rpc-url $SEPOLIA_RPC_URL \
  --broadcast \
  --verify
```

## 📝 合约地址

### Sepolia 测试网部署

> **部署待完成** - 运行上述部署脚本后，合约地址将更新在此处

| 合约 | 地址 | 说明 |
|------|------|------|
| NFT Implementation | 0x61d9766F266257D7856b41ecA7a6B1a663521703 | NFT 逻辑合约 |
| NFT Proxy | 0xCB86ECE00eEae018D246ab79E77f856e48BD2566 | **NFT 主合约（使用此地址）** |
| Market V1 Implementation | 0x5867A33d83dcd5C80a3816AE1Fc15Ee3D37e1786 | 市场 V1 逻辑合约 |
| Market V2 Implementation | 0xcb86E5Ace2D599dcd33488D2B007ECAF1F806Bd5 | 市场 V2 逻辑合约 |
| Market Proxy | 0x8024E616fbFC608A6262e1e9F4ecDf3c2Dc242e6 | **市场主合约（使用此地址）** |

### Etherscan 验证

| 合约 | 地址 | Etherscan |
|------|------|-----------|
| NFT Implementation | 0x61d9766F266257D7856b41ecA7a6B1a663521703 | [查看](https://sepolia.etherscan.io/address/0x61d9766F266257D7856b41ecA7a6B1a663521703) |
| NFT Proxy | 0xCB86ECE00eEae018D246ab79E77f856e48BD2566 | [查看](https://sepolia.etherscan.io/address/0xCB86ECE00eEae018D246ab79E77f856e48BD2566) |
| Market V1 Implementation | 0x5867A33d83dcd5C80a3816AE1Fc15Ee3D37e1786 | [查看](https://sepolia.etherscan.io/address/0x5867A33d83dcd5C80a3816AE1Fc15Ee3D37e1786) |
| Market V2 Implementation | 0xcb86E5Ace2D599dcd33488D2B007ECAF1F806Bd5 | [查看](https://sepolia.etherscan.io/address/0xcb86E5Ace2D599dcd33488D2B007ECAF1F806Bd5) |
| **Market Proxy (主合约)** | **0x8024E616fbFC608A6262e1e9F4ecDf3c2Dc242e6** | [查看](https://sepolia.etherscan.io/address/0x8024E616fbFC608A6262e1e9F4ecDf3c2Dc242e6) |



## 🔧 核心功能详解

### V1: 基础市场功能

#### 上架 NFT

```solidity
// 1. 授权市场合约
nft.approve(marketAddress, tokenId);

// 2. 上架
market.listNFT(tokenId, price);
```

#### 购买 NFT

```solidity
market.buyNFT{value: price}(tokenId);
```

### V2: 离线签名上架

#### 优势
- 🎯 **一次性授权**: 只需一次 `setApprovalForAll`
- 💰 **节省 gas**: 上架时无需链上交易
- 🔒 **安全**: EIP-712 签名标准

#### 使用流程

**1. 一次性授权（链上）**
```solidity
nft.setApprovalForAll(marketAddress, true);
```

**2. 生成签名（链下）**
```javascript
const domain = {
  name: 'NFTMarketV2',
  version: '2',
  chainId: chainId,
  verifyingContract: marketAddress
};

const types = {
  ListNFT: [
    { name: 'tokenId', type: 'uint256' },
    { name: 'price', type: 'uint256' },
    { name: 'nonce', type: 'uint256' },
    { name: 'deadline', type: 'uint256' }
  ]
};

const value = {
  tokenId: tokenId,
  price: price,
  nonce: await market.nonces(seller),
  deadline: deadline
};

const signature = await signer._signTypedData(domain, types, value);
const { v, r, s } = ethers.utils.splitSignature(signature);
```

**3. 上架（任何人可调用 - 链上）**
```solidity
market.listNFTWithPermit(tokenId, price, deadline, v, r, s);
```

## 🛡️ 安全特性

- ✅ **UUPS 代理模式**: 只有 owner 可以升级
- ✅ **存储布局兼容**: V2 继承 V1，不覆盖存储
- ✅ **EIP-712 签名**: 标准化签名，防止重放攻击
- ✅ **Nonce 机制**: 每个签名后 nonce 递增
- ✅ **Deadline 检查**: 签名有时间限制
- ✅ **OpenZeppelin 库**: 经过审计的合约库

## 📈 升级测试示例

### 状态保持测试

```solidity
function testV2ListingsPreservedAfterUpgrade() public {
    // 在 V1 中创建多个上架
    vm.startPrank(seller);
    nft.approve(address(marketV1), 0);
    nft.approve(address(marketV1), 1);
    marketV1.listNFT(0, 1 ether);
    marketV1.listNFT(1, 2 ether);
    vm.stopPrank();

    // 升级到 V2
    marketV2Implementation = new NFTMarketV2();
    marketV1.upgradeToAndCall(
        address(marketV2Implementation),
        abi.encodeWithSelector(NFTMarketV2.initializeV2.selector)
    );
    marketV2 = NFTMarketV2(payable(address(marketProxy)));

    // 验证所有上架信息保持不变
    (, uint256 price0, bool isListed0) = marketV2.getListing(0);
    (, uint256 price1, bool isListed1) = marketV2.getListing(1);
    
    assertEq(price0, 1 ether);  // ✅ 价格不变
    assertEq(price1, 2 ether);  // ✅ 价格不变
    assertTrue(isListed0);       // ✅ 状态不变
    assertTrue(isListed1);       // ✅ 状态不变
}
```

## 🎯 Gas 优化

| 操作 | V1 方式 | V2 方式 | 节省 |
|------|---------|---------|------|
| 授权 | 每个 NFT approve | 一次 setApprovalForAll | ~50% |
| 上架 | 链上交易 | 离线签名 + 任何人提交 | 灵活性提升 |

## 📚 参考资料

- [EIP-712: Typed structured data hashing and signing](https://eips.ethereum.org/EIPS/eip-712)
- [EIP-1967: Proxy Storage Slots](https://eips.ethereum.org/EIPS/eip-1967)
- [OpenZeppelin Upgradeable Contracts](https://docs.openzeppelin.com/contracts/4.x/upgradeable)
- [UUPS Proxies Tutorial](https://docs.openzeppelin.com/contracts/4.x/api/proxy#UUPSUpgradeable)

## 📝 开发任务清单

- [x] 实现可升级的 ERC721 合约
- [x] 实现 NFT Market V1（基础功能）
- [x] 实现 NFT Market V2（离线签名上架）
- [x] 编写全面的测试用例
- [x] 添加升级测试（状态保持）
- [x] 创建部署脚本
- [x] 创建升级脚本
- [ ] 部署到 Sepolia 测试网
- [ ] 在 Etherscan 开源验证
- [ ] 更新 README 中的合约地址

## 📄 License

MIT

---

**开发日期**: 2026-01-02  
**项目**: Day19P1 - Upgradeable NFT Market  
**作者**: ETH Chiang Mai Bootcamp
