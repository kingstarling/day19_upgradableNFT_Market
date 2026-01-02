# 部署到测试网和开源验证 - 完整指南

## 📋 前置准备

### 1. 获取必要的密钥和 URL

你需要准备以下信息：

#### a. 获取 Sepolia 测试网 ETH
- 访问 [Sepolia Faucet](https://sepoliafaucet.com/) 或 [Alchemy Faucet](https://sepoliafaucet.com/)
- 连接钱包获取测试 ETH（建议至少 0.5 ETH）

#### b. 获取 RPC URL
- 选项1: [Infura](https://infura.io/)
  - 注册账号
  - 创建项目
  - 复制 Sepolia RPC URL: `https://sepolia.infura.io/v3/YOUR_PROJECT_ID`
  
- 选项2: [Alchemy](https://www.alchemy.com/)
  - 注册账号
  - 创建 App（选择 Sepolia 网络）
  - 复制 HTTPS URL

#### c. 获取 Etherscan API Key
- 访问 [Etherscan](https://etherscan.io/)
- 注册/登录账号
- 进入 [API Keys](https://etherscan.io/myapikey) 页面
- 创建新的 API Key

#### d. 导出私钥
- **警告**: 只用于测试网！永远不要暴露主网私钥
- MetaMask: 账户详情 → 导出私钥
- 格式: `0x...` (带 0x 前缀)

---

## 🚀 步骤 1: 配置环境变量

在 `day19P1` 目录下创建 `.env` 文件：

```bash
cd /Users/wangrenchang/Desktop/ETHChingMai/day19P1
```

创建 `.env` 文件（基于 `.env.example`）：

```bash
PRIVATE_KEY=0x你的私钥
SEPOLIA_RPC_URL=https://sepolia.infura.io/v3/YOUR_PROJECT_ID
ETHERSCAN_API_KEY=你的Etherscan_API_Key
```

**检查配置**:
```bash
# 确保 .env 文件配置正确
cat .env
```

---

## 🚀 步骤 2: 部署 V1 到 Sepolia

### 2.1 执行部署命令

```bash
forge script script/Deploy.s.sol:DeployScript \
  --rpc-url sepolia \
  --broadcast \
  --verify \
  -vvvv
```

**参数说明**:
- `--rpc-url sepolia`: 使用 foundry.toml 中配置的 sepolia RPC
- `--broadcast`: 实际发送交易到链上
- `--verify`: 自动在 Etherscan 验证合约
- `-vvvv`: 详细日志输出

### 2.2 等待部署完成

部署过程会输出类似：

```
== Logs ==
NFT Implementation deployed at: 0x1111...
NFT Proxy deployed at: 0x2222...
Market V1 Implementation deployed at: 0x3333...
Market Proxy deployed at: 0x4444...

=== Deployment Summary ===
NFT Implementation: 0x1111...
NFT Proxy (use this): 0x2222...
Market V1 Implementation: 0x3333...
Market Proxy (use this): 0x4444...
```

### 2.3 记录合约地址

**立即保存** 以下地址到记事本：
- ✅ NFT Implementation: `0x1111...`
- ✅ NFT Proxy: `0x2222...`
- ✅ Market V1 Implementation: `0x3333...`
- ✅ Market Proxy: `0x4444...`

---

## 🚀 步骤 3: 升级到 V2

### 3.1 设置 Market Proxy 地址

```bash
export MARKET_PROXY_ADDRESS=0x4444...  # 替换为实际地址
```

### 3.2 执行升级命令

```bash
forge script script/Upgrade.s.sol:UpgradeScript \
  --rpc-url sepolia \
  --broadcast \
  --verify \
  -vvvv
```

### 3.3 记录 V2 Implementation 地址

输出应该类似：

```
== Logs ==
Market V2 Implementation deployed at: 0x5555...
Market upgraded to V2
New version: 2.0.0

=== Upgrade Summary ===
Market V2 Implementation: 0x5555...
Market Proxy (same address): 0x4444...
```

记录：
- ✅ Market V2 Implementation: `0x5555...`

---

## 📝 步骤 4: 更新 README.md

编辑 `README.md`，找到 **合约地址** 部分，更新为：

```markdown
## 📝 合约地址

### Sepolia 测试网部署

| 合约 | 地址 | Etherscan |
|------|------|-----------|
| NFT Implementation | `0x1111...` | [查看](https://sepolia.etherscan.io/address/0x1111...) |
| NFT Proxy | `0x2222...` | [查看](https://sepolia.etherscan.io/address/0x2222...) |
| Market V1 Implementation | `0x3333...` | [查看](https://sepolia.etherscan.io/address/0x3333...) |
| Market V2 Implementation | `0x5555...` | [查看](https://sepolia.etherscan.io/address/0x5555...) |
| **Market Proxy (主合约)** | **`0x4444...`** | [查看](https://sepolia.etherscan.io/address/0x4444...) |

**使用说明**:
- NFT 交互使用: `NFT Proxy` 地址
- 市场交互使用: `Market Proxy` 地址
- 代理合约地址固定，升级后不变
```

---

## 🐙 步骤 5: 创建 GitHub 仓库

### 5.1 初始化 Git（如果还没有）

```bash
cd /Users/wangrenchang/Desktop/ETHChingMai/day19P1
git init
```

### 5.2 创建 .gitignore（已存在，确认内容）

```bash
cat .gitignore
# 应该包含：
# out/
# cache/
# .env
# broadcast/
```

### 5.3 提交代码

```bash
git add .
git commit -m "feat: upgradeable NFT market with EIP-712 signature listing

- Implement UUPS upgradeable NFT and Market contracts
- V1: Basic marketplace (list, delist, buy, update price)
- V2: EIP-712 signature-based listing
- Complete test suite (16/16 tests passed)
- Deployment and upgrade scripts
- Deployed to Sepolia testnet and verified on Etherscan"
```

### 5.4 在 GitHub 创建远程仓库

1. 访问 [GitHub](https://github.com/new)
2. 仓库名: `upgradeable-nft-market` (或你喜欢的名字)
3. 描述: "Upgradeable NFT Marketplace with EIP-712 Signature Listing (UUPS Proxy)"
4. 选择 **Public**
5. **不要** 初始化 README（我们已经有了）
6. 点击 **Create repository**

### 5.5 推送代码

复制 GitHub 提供的命令（类似）：

```bash
git remote add origin https://github.com/YOUR_USERNAME/upgradeable-nft-market.git
git branch -M main
git push -u origin main
```

---

## ✅ 步骤 6: 验证部署结果

### 6.1 检查 Etherscan 验证状态

访问每个合约的 Etherscan 页面，确认：

- ✅ 合约代码已验证（显示绿色对勾 ✓）
- ✅ 可以看到 Solidity 源代码
- ✅ Read Contract / Write Contract 功能可用

### 6.2 测试合约交互

在 Etherscan 上测试：

**NFT Proxy**:
1. Read Contract → `owner()` - 应该是你的地址
2. Read Contract → `getCurrentTokenId()` - 应该是 3

**Market Proxy**:
1. Read Contract → `version()` - 应该是 "2.0.0"
2. Read Contract → `nftContract()` - 应该是 NFT Proxy 地址

---

## 📋 步骤 7: 完成 README 检查清单

确保 README.md 包含：

- ✅ 项目概述和功能说明
- ✅ **合约地址表格**（Sepolia 测试网）
- ✅ **Etherscan 验证链接**
- ✅ 部署和升级指南
- ✅ 测试结果（16/16 测试通过）
- ✅ 升级测试说明（状态保持）
- ✅ GitHub 仓库链接

---

## 🎯 最终检查清单

完成后，你应该有：

- ✅ 合约部署到 Sepolia 测试网
- ✅ 所有合约在 Etherscan 上验证
- ✅ README.md 包含所有合约地址
- ✅ GitHub 仓库已创建并推送代码
- ✅ test-logs.txt 包含测试日志
- ✅ 升级测试用例存在并通过

---

## 🔧 常见问题排查

### 问题 1: 部署时 Gas 不足

**错误**: `Error: insufficient funds for gas * price + value`

**解决**:
```bash
# 检查余额
cast balance YOUR_ADDRESS --rpc-url sepolia

# 从水龙头获取更多测试 ETH
```

### 问题 2: Etherscan 验证失败

**错误**: `Verification failed`

**解决**:
```bash
# 手动验证
forge verify-contract \
  --chain-id 11155111 \
  --constructor-args $(cast abi-encode "constructor()") \
  CONTRACT_ADDRESS \
  src/NFTMarketV1.sol:NFTMarketV1 \
  --etherscan-api-key $ETHERSCAN_API_KEY
```

### 问题 3: RPC URL 无法连接

**错误**: `Error: failed to get chain id`

**解决**:
```bash
# 测试连接
cast chain-id --rpc-url $SEPOLIA_RPC_URL

# 如果失败，检查 RPC URL 是否正确
echo $SEPOLIA_RPC_URL
```

---

## 📸 提交要求总结

提交到作业系统时，确保包含：

1. **GitHub 仓库链接**
2. **README.md 包含**:
   - 代理合约地址
   - V1 实现合约地址
   - V2 实现合约地址
   - Etherscan 验证链接
3. **测试日志** (test-logs.txt)
4. **升级测试用例代码** (已在 test/NFTMarket.t.sol)

---

**准备好了吗？按照上述步骤一步一步执行即可！遇到问题随时告诉我。** 🚀
