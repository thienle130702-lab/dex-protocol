// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {StakingReward} from "src/core/StakingReward.sol";
import {Test} from "forge-std/Test.sol";
import {MockERC20} from "src/tokens/MockERC20.sol";
import {RogStringX} from "src/tokens/RogStringX.sol";

contract StakingRewardHandler is Test {
    MockERC20 public stakeToken;
    RogStringX public rewardToken;
    StakingReward public stakingReward;

    uint256 public sumAmountUserStaked;
    uint256 public rewardRateBefore;
    uint256 public totalWithdraw;
    uint256 public totalPaid;

    address[] public users;
    address public currentUser;

    constructor(MockERC20 _stakeToken, RogStringX _rewardToken, StakingReward _stakingReward) {
        rewardToken = _rewardToken;
        stakeToken = _stakeToken;
        stakingReward = _stakingReward;

        users.push(makeAddr("alice"));
        users.push(makeAddr("bob"));
        users.push(makeAddr("charlie"));

        for (uint256 i = 0; i < users.length; i++) {
            stakeToken.mint(users[i], 1_000_000e18);
        }
    }

    modifier makeUser(uint256 seed) {
        currentUser = users[seed % users.length];
        vm.startPrank(currentUser);
        _;
        vm.stopPrank();
    }

    function stakeHandle(uint256 seed, uint256 amount) public makeUser(seed) {
        uint256 balance = stakeToken.balanceOf(currentUser);
        if (balance == 0) return;
        amount = bound(amount, 1, balance);
        stakeToken.mint(currentUser, amount);
        stakeToken.approve(address(stakingReward), amount);
        stakingReward.stake(amount);

        sumAmountUserStaked += amount;
    }

    function withDrawHandle(uint256 seed, uint256 amount) public makeUser(seed) {
        if (stakingReward.stakedAmount(address(currentUser)) == 0) return;

        amount = bound(amount, 1, stakingReward.stakedAmount(address(currentUser)));

        stakingReward.withdraw(amount);
        totalWithdraw += amount;
    }

    function claimRewardHandle(uint256 seed) public makeUser(seed) {
        if (stakingReward.earned(currentUser) == 0) return;
        uint256 before = rewardToken.balanceOf(currentUser);
        stakingReward.claimReward();
        uint256 paid = rewardToken.balanceOf(currentUser) - before;
        totalPaid += paid;
    }

    function warpTime(uint256 seed) public {
        vm.warp(block.timestamp + bound(seed, 1, 3 days));
    }

    function usersLength() public view returns (uint256) {
        return users.length;
    }

    function usersAt(uint256 i) public view returns (address) {
        return users[i];
    }
}
