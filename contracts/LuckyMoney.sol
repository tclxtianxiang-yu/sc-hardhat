// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.28;

contract LuckyMoney {
    // owner of the contract
    address public owner;
    // balance of the contract
    uint256 public balance;
    // num of LuckyMoney
    uint256 public num;


    // Events
    event OwnerInitialized(address indexed owner);
    event LuckyMoneyCreated(uint256 num, uint256 amount);
    event LuckyMoneyDistributed(address indexed to, uint256 amount);
    event OwnerReset();

    // initial the contract
    function initOwner(address _owner) public {
        require(owner == address(0), "Already initialized");
        owner = _owner;
        emit OwnerInitialized(_owner);
    }

    // reset the contract when red packets are exhausted
    function reset() public {
        require(num == 0 && balance == 0, "Not exhausted");
        owner = address(0);
        emit OwnerReset();
    }

    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }

    // create a LuckyMoney
    // create a LuckyMoney
    function createLuckyMoney(uint256 _num, uint256 _amount) public payable onlyOwner {
        require(msg.value == _amount, "Amount mismatch");
        num = _num;
        balance = _amount;
        emit LuckyMoneyCreated(_num, _amount);
    }

    // give out money
    function giveOutMoney(address _to) public {
        require(num > 0, "no LuckyMoney");
        if (num == 1) {
            payable(_to).transfer(balance);
            emit LuckyMoneyDistributed(_to, balance);
            balance -= balance;
        } else if (num > 1) {
            // random a number of money in accordance with the num of LuckyMoney
            // Double Average Algorithm: money = random % (balance / num * 2)
            uint256 avg = balance / num;
            uint256 max = avg * 2;
            // ensure max is at least 1 to avoid modulo by zero
            if (max == 0) max = 1;
            
            uint256 random = uint256(keccak256(abi.encodePacked(block.timestamp, block.prevrandao, num, balance)));
            uint256 money = random % max;
            
            // Ensure at least 1 wei is distributed if possible, and money doesn't exceed balance
            if (money == 0) money = 1;
            if (money > balance) money = balance; // Should not happen with double average but safety first
            
            payable(_to).transfer(money);
            emit LuckyMoneyDistributed(_to, money);
            balance -= money;
        }
        num--;
    }
}