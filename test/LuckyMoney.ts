import assert from "node:assert/strict";
import { describe, it } from "node:test";
import { network } from "hardhat";
import { parseEther } from "viem";

describe("LuckyMoney", async function () {
    const { viem } = await network.connect();
    const publicClient = await viem.getPublicClient();
    const [ownerWallet, user1Wallet, user2Wallet] = await viem.getWalletClients();

    it("Should initialize owner correctly", async function () {
        const luckyMoney = await viem.deployContract("LuckyMoney");

        await luckyMoney.write.initOwner([ownerWallet.account.address]);
        const storedOwner = await luckyMoney.read.owner();

        assert.equal(storedOwner.toLowerCase(), ownerWallet.account.address.toLowerCase());
    });

    it("Should fail if initOwner is called twice", async function () {
        const luckyMoney = await viem.deployContract("LuckyMoney");
        await luckyMoney.write.initOwner([ownerWallet.account.address]);

        await assert.rejects(async () => {
            await luckyMoney.write.initOwner([user1Wallet.account.address]);
        }, (err: any) => err.message.includes("Already initialized"));
    });

    it("Should allow owner to create lucky money", async function () {
        const luckyMoney = await viem.deployContract("LuckyMoney");
        await luckyMoney.write.initOwner([ownerWallet.account.address]);

        // Fund the contract so it can distribute money later (though create doesn't need it, it's good practice)
        // Actually createLuckyMoney just sets state.
        const amount = parseEther("10");

        await luckyMoney.write.createLuckyMoney([10n, amount], { account: ownerWallet.account });

        const num = await luckyMoney.read.num();
        const balance = await luckyMoney.read.balance();

        assert.equal(num, 10n);
        assert.equal(balance, amount);
    });

    it("Should fail if non-owner creates lucky money", async function () {
        const luckyMoney = await viem.deployContract("LuckyMoney");
        await luckyMoney.write.initOwner([ownerWallet.account.address]);

        await assert.rejects(async () => {
            await luckyMoney.write.createLuckyMoney([10n, parseEther("1")], { account: user1Wallet.account });
        }, (err: any) => err.message.includes("Not owner"));
    });

    it("Should distribute money correctly using Double Average algorithm", async function () {
        const luckyMoney = await viem.deployContract("LuckyMoney");
        await luckyMoney.write.initOwner([ownerWallet.account.address]);

        // Fund the contract
        const testClient = await viem.getTestClient();
        await testClient.setBalance({
            address: luckyMoney.address,
            value: parseEther("100"),
        });

        const totalAmount = parseEther("10");
        const totalNum = 5n;
        await luckyMoney.write.createLuckyMoney([totalNum, totalAmount], { account: ownerWallet.account });

        // User 1 grabs money
        await luckyMoney.write.giveOutMoney([user1Wallet.account.address], { account: user1Wallet.account });

        const numAfter1 = await luckyMoney.read.num();
        const balanceAfter1 = await luckyMoney.read.balance();

        assert.equal(numAfter1, totalNum - 1n);
        assert.ok(balanceAfter1 < totalAmount);

        // Check Double Average constraint: money < (balance / num) * 2
        // Initial: 10 / 5 * 2 = 4. Max money should be 4.
        const moneyReceived = totalAmount - balanceAfter1;
        const maxAllowed = (totalAmount / totalNum) * 2n;

        // Note: The algorithm uses the state at the moment of execution.
        // money = random % max
        // max = (balance / num) * 2
        // So money < max.
        // However, if max is small, it might be just 1.

        // We can't easily predict the random number here without mocking, 
        // but we can check it didn't exceed the theoretical max (approximately).
        // Since we are using Hardhat network, block.prevrandao might be 0 or fixed.

        assert.ok(moneyReceived < maxAllowed + parseEther("0.000000000000000001")); // Add tiny buffer for rounding? No, it's integer math.
        // Actually, money = random % max. So money is strictly less than max.
        assert.ok(moneyReceived < maxAllowed);
    });
});
