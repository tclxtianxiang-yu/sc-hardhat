import { buildModule } from "@nomicfoundation/hardhat-ignition/modules";

export default buildModule("LuckyMoneyModule", (m) => {
    const luckyMoney = m.contract("LuckyMoney");

    // We do NOT call initOwner here.
    // The owner will be initialized by the first user who interacts with the contract via the frontend.

    return { luckyMoney };
});
