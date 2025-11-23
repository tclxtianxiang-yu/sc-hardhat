# LuckyMoney 合约部署指南

本指南将帮助您将 LuckyMoney 合约部署到以太坊测试网（Sepolia）。

## 前置准备

### 1. 获取测试 ETH

访问 [Sepolia Faucet](https://sepoliafaucet.com/) 获取测试 ETH。

### 2. 获取 Alchemy API Key

1. 访问 [Alchemy](https://www.alchemy.com/)
2. 创建免费账户
3. 创建新的 App，选择 "Ethereum" → "Sepolia"
4. 复制 API Key

### 3. 准备部署账户私钥

从 MetaMask 导出私钥：
- 打开 MetaMask
- 账户详情 → 显示私钥
- **⚠️ 警告：切勿分享或提交私钥到 Git！**

## 配置步骤

### 1. 安装依赖

```bash
npm install --save-dev @nomicfoundation/hardhat-toolbox
```

### 2. 设置配置变量（环境变量）

Hardhat 3.0 的 `configVariable()` 从**环境变量**读取配置。有两种方式设置：

#### 方式 1: 使用 `.env` 文件（推荐）

1. 安装 `dotenv`:
```bash
npm install --save-dev dotenv
```

2. 创建 `.env` 文件：
```bash
# .env
SEPOLIA_RPC_URL=https://eth-sepolia.g.alchemy.com/v2/YOUR_API_KEY
SEPOLIA_PRIVATE_KEY=your_private_key_without_0x_prefix
ETHERSCAN_API_KEY=your_etherscan_api_key
```

3. 在 `hardhat.config.ts` 顶部添加：
```typescript
import "dotenv/config";  // 添加这一行
import hardhatToolboxViemPlugin from "@nomicfoundation/hardhat-toolbox-viem";
import { configVariable, defineConfig } from "hardhat/config";

// ... 其余配置
```

#### 方式 2: 直接在命令行设置（临时）

```bash
export SEPOLIA_RPC_URL="https://eth-sepolia.g.alchemy.com/v2/YOUR_API_KEY"
export SEPOLIA_PRIVATE_KEY="your_private_key"

# 然后运行部署
npx hardhat ignition deploy ignition/modules/LuckyMoney.ts --network sepolia
```

**⚠️ 安全提示**：
- `.env` 文件应该已在 `.gitignore` 中
- 切勿提交 `.env` 到 Git
- 删除之前创建的 `vars.json`（不需要）

### 3. 验证配置

您的 `hardhat.config.ts` 应该是这样的：

```typescript
import "dotenv/config";  // ← 添加这一行
import hardhatToolboxViemPlugin from "@nomicfoundation/hardhat-toolbox-viem";
import { configVariable, defineConfig } from "hardhat/config";

export default defineConfig({
  plugins: [hardhatToolboxViemPlugin],
  solidity: {
    profiles: {
      default: {
        version: "0.8.28",
      },
      production: {
        version: "0.8.28",
        settings: {
          optimizer: {
            enabled: true,
            runs: 200,
          },
        },
      },
    },
  },
  networks: {
    hardhatMainnet: {
      type: "edr-simulated",
      chainType: "l1",
    },
    hardhatOp: {
      type: "edr-simulated",
      chainType: "op",
    },
    sepolia: {
      type: "http",
      chainType: "l1",
      url: configVariable("SEPOLIA_RPC_URL"),
      accounts: [configVariable("SEPOLIA_PRIVATE_KEY")],
    },
  },
});
```

## 部署合约

### 方式 1: 使用 Hardhat Ignition（推荐）

```bash
npx hardhat ignition deploy ignition/modules/LuckyMoney.ts --network sepolia
```

部署完成后，记录合约地址：
```
LuckyMoneyModule#LuckyMoney - 0x...
```

### 方式 2: 使用 Hardhat 脚本

创建 `scripts/deploy.ts`:

```typescript
import { ethers } from "hardhat";

async function main() {
  const LuckyMoney = await ethers.getContractFactory("LuckyMoney");
  const luckyMoney = await LuckyMoney.deploy();
  await luckyMoney.waitForDeployment();
  
  const address = await luckyMoney.getAddress();
  console.log("LuckyMoney deployed to:", address);
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
```

运行部署：
```bash
npx hardhat run scripts/deploy.ts --network sepolia
```

## 验证合约（可选但推荐）

### 方法 1: 使用 Hardhat Ignition 自动验证

部署时添加 `--verify` 参数：

```bash
npx hardhat ignition deploy ignition/modules/LuckyMoney.ts --network sepolia --verify
```

Ignition 会自动验证部署的合约。

### 方法 2: 手动验证（如果自动验证失败）

首先，确保已安装验证插件（应该已包含在 `hardhat-toolbox-viem` 中）。

**获取 Etherscan API Key**：
1. 访问 [Etherscan](https://etherscan.io/)
2. 注册并登录
3. 前往 API Keys 页面创建新 Key

**设置 API Key**：
```bash
npx hardhat vars set ETHERSCAN_API_KEY
# 输入你的 Etherscan API Key
```

**手动验证合约**：
```bash
npx hardhat verify --network sepolia DEPLOYED_CONTRACT_ADDRESS
```

示例：
```bash
npx hardhat verify --network sepolia 0xa513E6E4b8f2a923D98304ec87F64353C4D5C853
```

验证成功后，您可以在 [Sepolia Etherscan](https://sepolia.etherscan.io/) 上查看和交互合约源码。

## 部署后配置

### 1. 更新前端配置

将部署的合约地址更新到：
- `sc-lucky-money-website/src/app/page.tsx`
- `sc-lucky-money-website/src/components/OwnerDashboard.tsx`
- `sc-lucky-money-website/src/components/UserDashboard.tsx`

```typescript
const CONTRACT_ADDRESS = '0xYOUR_DEPLOYED_ADDRESS'
```

### 2. 更新 Wagmi 配置

在 `sc-lucky-money-website/src/config/wagmi.ts` 中，确保已包含 Sepolia：

```typescript
import { sepolia } from 'wagmi/chains'

export const config = createConfig({
  chains: [sepolia, mainnet],
  // ...
})
```

### 3. 更新 Subgraph 配置

将合约地址更新到 `sc-graph/subgraph.yaml`：

```yaml
dataSources:
  - kind: ethereum/contract
    name: LuckyMoney
    network: sepolia
    source:
      address: "0xYOUR_DEPLOYED_ADDRESS"
      abi: LuckyMoney
      startBlock: 0  # 可以设置为部署区块号以加快索引
```

## 故障排除

### 错误：insufficient funds

- 确保部署账户有足够的 Sepolia ETH
- 从 faucet 获取更多测试 ETH

### 错误：Configuration variable not set

**原因**：`configVariable()` 无法找到环境变量。

**解决方案**：
1. 确认已创建 `.env` 文件
2. 确认在 `hardhat.config.ts` 顶部添加了 `import "dotenv/config"`
3. 重新运行部署命令

```bash
# 检查 .env 文件是否存在
cat .env

# 安装 dotenv
npm install --save-dev dotenv

# 重新部署
npx hardhat ignition deploy ignition/modules/LuckyMoney.ts --network sepolia
```

### 错误：invalid API key

- 检查 Alchemy API Key 是否正确
- 确认 API Key 对应 Sepolia 网络
- 确认 `.env` 中没有多余的空格或引号

### 错误：nonce too low

- 等待几秒后重试
- 或在 MetaMask 中重置账户（Settings → Advanced → Reset Account）

### 错误：Cannot find module 'dotenv'

```bash
npm install --save-dev dotenv
```

## 安全提示

1. **切勿提交 `.env` 文件到 Git**
   - `.env` 应该已在 `.gitignore` 中
   - 可以创建 `.env.example` 作为模板：
   ```bash
   # .env.example
   SEPOLIA_RPC_URL=https://eth-sepolia.g.alchemy.com/v2/YOUR_API_KEY
   SEPOLIA_PRIVATE_KEY=your_private_key_here
   ETHERSCAN_API_KEY=your_etherscan_api_key
   ```

2. **使用测试账户**
   - 不要使用主网账户的私钥
   - 为测试网创建专用账户

3. **验证部署**
   - 在 Etherscan 上检查合约
   - 使用 MetaMask 或其他钱包测试交互

4. **环境变量管理**
   - 生产环境使用更安全的密钥管理方案
   - 考虑使用 HashiCorp Vault 或 AWS Secrets Manager

## 相关链接

- [Sepolia Faucet](https://sepoliafaucet.com/)
- [Alchemy Dashboard](https://dashboard.alchemy.com/)
- [Sepolia Etherscan](https://sepolia.etherscan.io/)
- [Hardhat Documentation](https://hardhat.org/docs)
