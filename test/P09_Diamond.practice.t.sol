// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Diamond} from "../src/diamond/Diamond.sol";
import {OwnerFacet} from "../src/diamond/OwnerFacet.sol";
import {CounterFacetV1} from "../src/diamond/CounterFacetV1.sol";
import {CounterFacetV2} from "../src/diamond/CounterFacetV2.sol";
import "forge-std/console.sol";

interface Vm {
    function prank(address) external;
    function prank(address msgSender, address txOrigin) external;
}

interface IDiamondCut {
    function diamondCut(bytes4[] calldata selectors, address facet) external;
    function facetOf(bytes4 selector) external view returns (address);
}

interface IOwnerFacet {
    function diamondOwner() external view returns (address);
    function transferDiamondOwnership(address newOwner) external;
}

interface ICounterFacetV1 {
    function setValue(uint256 newValue) external;
    function getValue() external view returns (uint256);
    function version() external view returns (uint256);
}

interface ICounterFacetV2 is ICounterFacetV1 {
    function increment() external;
}

/// @notice Student-facing Diamond practice test.
/// @dev This file is intentionally compilable but failing. Students fill the TODOs.
contract DiamondPracticeTest {
    Vm internal constant VM =
        Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    address internal constant ATTACKER = address(0xBEEF);
    uint256 internal constant INITIAL_VALUE = 7;

    function testDiamondCutAndReplaceFlow() external {
        Diamond diamond = new Diamond(address(this));
        OwnerFacet ownerFacet = new OwnerFacet();
        CounterFacetV1 counterV1 = new CounterFacetV1();

        bytes4[] memory ownerSelectors = _buildOwnerSelectors();
        console.log("pass 1");

        bytes4[] memory counterSelectorsV1 = _buildCounterSelectorsV1();
        console.log("pass 2");

        _registerInitialFacets(diamond, ownerSelectors, ownerFacet, counterSelectorsV1, counterV1);
        console.log("pass 3");
        
        _assertInitialFlow(diamond);
        console.log("pass 4");

        CounterFacetV2 counterV2 = new CounterFacetV2();
        bytes4[] memory counterSelectorsV2 = _buildCounterSelectorsV2();
        console.log("pass 5");

        _assertAttackerCannotCut(diamond, counterSelectorsV2, counterV2);
        console.log("pass 6");

        _assertInvalidFacetFails(diamond, counterSelectorsV2);
        console.log("pass 7");

        _upgradeAsOwner(diamond, counterSelectorsV2, counterV2);
        console.log("pass 8");

        _assertPostUpgradeFlow(diamond);
        console.log("pass 9");
    }

    // TODO(student): register OwnerFacet selectors only.
    function _buildOwnerSelectors() internal pure returns (bytes4[] memory selectors) {
        selectors = new bytes4[](2);
        selectors[0] = IOwnerFacet.diamondOwner.selector;
        selectors[1] = IOwnerFacet.transferDiamondOwnership.selector;
    }

    // TODO(student): register CounterFacetV1 selectors only.
    function _buildCounterSelectorsV1() internal pure returns (bytes4[] memory selectors) {
        selectors = new bytes4[](3);
        selectors[0] = ICounterFacetV1.setValue.selector;
        selectors[1] = ICounterFacetV1.getValue.selector;
        selectors[2] = ICounterFacetV1.version.selector;
    }

    // TODO(student): owner performs the initial cuts for OwnerFacet and CounterFacetV1.
    function _registerInitialFacets(
        Diamond diamond,
        bytes4[] memory ownerSelectors,
        OwnerFacet ownerFacet,
        bytes4[] memory counterSelectorsV1,
        CounterFacetV1 counterV1
    ) internal {
        IDiamondCut(address(diamond)).diamondCut(ownerSelectors, address(ownerFacet));
        IDiamondCut(address(diamond)).diamondCut(counterSelectorsV1, address(counterV1));
    }

    // TODO(student): owner, set/get/version should work through the diamond using CounterFacetV1.
    function _assertInitialFlow(Diamond diamond) internal {
        require(
            IOwnerFacet(address(diamond)).diamondOwner() == address(this),
            "TODO: owner facet must be registered"
        );
        
        ICounterFacetV1(address(diamond)).setValue(INITIAL_VALUE);
        require(
            ICounterFacetV1(address(diamond)).getValue() == INITIAL_VALUE,
            "TODO: set/get through V1"
        );

        require(
            ICounterFacetV1(address(diamond)).version() == 1,
            "TODO: version should be 1 before upgrade"
        );
    }

    // TODO(student): replace V1 selectors with V2 selectors and add increment().
    function _buildCounterSelectorsV2() internal pure returns (bytes4[] memory selectors) {
        selectors = new bytes4[](4);
        selectors[0] = ICounterFacetV1.setValue.selector;
        selectors[1] = ICounterFacetV1.getValue.selector;
        selectors[2] = ICounterFacetV1.version.selector;
        selectors[3] = ICounterFacetV2.increment.selector;
    }

    // TODO(student): attacker prank -> diamondCut(...) must fail.
    function _assertAttackerCannotCut(
        Diamond diamond,
        bytes4[] memory selectors,
        CounterFacetV2 counterV2
    ) internal {
        VM.prank(ATTACKER, ATTACKER);
        (bool ok,) = address(diamond).call(
            abi.encodeWithSelector(
                IDiamondCut.diamondCut.selector,
                selectors,
                address(counterV2)
            )
        );
        require(ok == false, "TODO: unauthorized diamondCut must fail");
    }

    // TODO(student): registering a non-contract facet address must fail.
    function _assertInvalidFacetFails(
        Diamond diamond,
        bytes4[] memory selectors
    ) internal {
        (bool ok,) = address(diamond).call(
            abi.encodeWithSelector(
                IDiamondCut.diamondCut.selector,
                selectors,
                address(0xCAFE)
            )
        );
        require(ok == false, "TODO: non-contract facet must fail");
    }

    // TODO(student): owner replaces CounterFacetV1 with CounterFacetV2.
    function _upgradeAsOwner(
        Diamond diamond,
        bytes4[] memory selectors,
        CounterFacetV2 counterV2
    ) internal {
        IDiamondCut(address(diamond)).diamondCut(selectors, address(counterV2));
    }

    // TODO(student): after upgrade version()==2, value is preserved, increment works, unknown selector reverts.
    function _assertPostUpgradeFlow(Diamond diamond) internal {
        require(
            ICounterFacetV2(address(diamond)).version() == 2,
            "TODO: version should be 2 after upgrade"
        );

        require(
            ICounterFacetV2(address(diamond)).getValue() == INITIAL_VALUE,
            "TODO: value must be preserved"
        );

        ICounterFacetV2(address(diamond)).increment();
        require(
            ICounterFacetV2(address(diamond)).getValue() == INITIAL_VALUE + 1,
            "FAIL"
        );

        (bool unknownSelectorOk,) = address(diamond).call(
            abi.encodeWithSignature("doesNotExist()")
        );
        require(
            unknownSelectorOk == false,
            "TODO: unknown selector should revert"
        );
    }
}
