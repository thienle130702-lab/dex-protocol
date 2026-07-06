// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {StakingReward} from "src/core/StakingReward.sol";
import {Test} from "forge-std/Test.sol";
import {MockERC20} from "src/tokens/MockERC20.sol";
import {RogStringX} from "src/tokens/RogStringX.sol";
import {StakingRewardHandler} from "test/StakingRewardHandler.sol";

contract StakingRewardInvariant is Test {
    MockERC20 stakingToken;
    RogStringX rewardToken;
    StakingReward stakingReward;
    StakingRewardHandler stakingRewardHandler;
    uint256 public funded;
    uint256 public lastRewardPerToken;

    function setUp() public {
        stakingToken = new MockERC20("LPToken", "LPT");
        rewardToken = new RogStringX();
        stakingReward = new StakingReward(address(stakingToken), address(rewardToken));
        stakingRewardHandler = new StakingRewardHandler(stakingToken, rewardToken, stakingReward);
        funded = 1_000_000e18;
        rewardToken.mint(address(stakingReward), funded);
        stakingReward.notifyRewardAmount(funded);

        targetContract(address(stakingRewardHandler));
    }

    function invariant_totalStakedMatchesSumOfUsers() public view {
        assertEq(stakingReward.totalStaked(), stakingRewardHandler.sumAmountUserStaked() - stakingRewardHandler.totalWithdraw());
    }

    function invariant_tokenBalanceCoversTotalStaked() public view {
        assertEq(stakingToken.balanceOf(address(stakingReward)), stakingReward.totalStaked());
    }

    function invariant_rewardPerTokenNeverDecreases() public {
        uint256 current = stakingReward.rewardPerTokenStored();
        assertGe(current, lastRewardPerToken);
        lastRewardPerToken = current;
    }

    function invariant_totalEarnedNeverExceedsRewardBalance() public view {
        uint256 totalEarn;
        uint256 userAmount = stakingRewardHandler.usersLength();
        for (uint256 i = 0; i < userAmount; i++) {
            totalEarn += stakingReward.earned(stakingRewardHandler.usersAt(i));
        }
        assertLe(totalEarn, rewardToken.balanceOf(address(stakingReward)));
    }

    function invariant_earnedNeverReverts() public view {
        uint256 userAmount = stakingRewardHandler.usersLength();
        for (uint256 i = 0; i < userAmount; i++) {
            stakingReward.earned(stakingRewardHandler.usersAt(i));
        }
    }

    function invariant_rewardPaidNeverExceedsFunded() public view {
        assertGe(funded, stakingRewardHandler.totalPaid());
    }

    function invariant_rewardPerTokenFrozenWhenZeroStaked() public view {
        if (stakingReward.totalStaked() == 0) {
            assertEq(stakingReward.rewardPerToken(), stakingReward.rewardPerTokenStored());
        }
    }

    function invariant_timestampsNeverExceedBounds() public view {
        assertLe(stakingReward.lastUpdateTime(), block.timestamp);
    }
}
