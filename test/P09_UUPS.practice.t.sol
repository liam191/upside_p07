// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
import {UUPSBoxV1} from "../src/uups/UUPSBoxV1.sol";
import {UUPSBoxV2} from "../src/uups/UUPSBoxV2.sol";
import "forge-std/console.sol";


interface Vm {
    function prank(address) external;
    function prank(address msgSender, address txOrigin) external;
}

/// @notice Student-facing UUPS practice test.
/// @dev This file is intentionally compilable but failing. Students fill the TODOs.
contract UUPSPracticeTest {
    Vm internal constant VM = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    address internal constant ATTACKER = address(0xBEEF);
    uint256 internal constant INITIAL_VALUE = 10;
    uint256 internal constant UPDATED_VALUE = 42;

    function testUUPSUpgradeFlow() external {
        UUPSBoxV1 implV1 = new UUPSBoxV1();

        bytes memory initData = _buildInitData();
        ERC1967Proxy proxy = new ERC1967Proxy(address(implV1), initData);

        UUPSBoxV1 boxV1 = UUPSBoxV1(address(proxy));
        _assertInitialized(boxV1);
        console.log("pass 1");

        _assertReinitializeFails(proxy);
        console.log("pass 2");
        
        _setValueAsOwner(boxV1);
        console.log("pass 3");

        UUPSBoxV2 implV2 = new UUPSBoxV2();
        _assertAttackerCannotUpgrade(proxy, boxV1, implV2);
        console.log("pass 4");

        _upgradeAsOwner(proxy, boxV1, implV2);
        console.log("pass 5");

        UUPSBoxV2 boxV2 = UUPSBoxV2(address(proxy));
        _assertUpgradeState(boxV2);
        console.log("pass 6");

        _assertIncrement(boxV2);
        console.log("pass 7");
    }

    // TODO(student): Build initializer calldata for initialize(INITIAL_VALUE, address(this)).
    // The default value is intentionally wrong so the test compiles and fails at a visible TODO point.
    function _buildInitData() internal view returns (bytes memory) {
        return abi.encodeCall(UUPSBoxV1.initialize, (INITIAL_VALUE, address(this)));
    }

    // TODO(student): Verify that initialization succeeded and value == INITIAL_VALUE.
    function _assertInitialized(UUPSBoxV1 boxV1) internal view {
        require(boxV1.value() == INITIAL_VALUE, "TODO: assert initialized state");
    }

    // TODO(student): Re-calling initialize on the proxy must fail.
    function _assertReinitializeFails(ERC1967Proxy proxy) internal {
        (bool ok,) = address(proxy).call(
            abi.encodeCall(UUPSBoxV1.initialize, (999, address(this)))
        );
        require(ok == false, "TODO: prove reinitialize fails");
    }

    // TODO(student): First prove attacker cannot call setValue, then prove owner can.
    function _setValueAsOwner(UUPSBoxV1 boxV1) internal {
        (bool ok,) = address(boxV1).call(abi.encodeCall(UUPSBoxV1.setValue, (UPDATED_VALUE)));
        require(ok == true, "TODO: attacker setValue must fail");

        require(boxV1.value() == UPDATED_VALUE, "TODO: owner setValue path");
    }

    // TODO(student): attacker prank -> upgradeToAndCall must fail.
    function _assertAttackerCannotUpgrade(
        ERC1967Proxy proxy,
        UUPSBoxV1 boxV1,
        UUPSBoxV2 implV2
    ) internal {
        VM.prank(ATTACKER, ATTACKER);
        (bool ok,) = address(proxy).call(
            abi.encodeWithSelector(boxV1.upgradeToAndCall.selector, address(implV2), bytes(""))
        );
        require(ok == false, "TODO: attacker upgrade must fail");
    }

    // TODO(student): owner upgrades proxy to V2 through upgradeToAndCall.
    function _upgradeAsOwner(
        ERC1967Proxy proxy,
        UUPSBoxV1 boxV1,
        UUPSBoxV2 implV2
    ) internal {
        (bool ok,) = address(proxy).call(
            abi.encodeWithSelector(boxV1.upgradeToAndCall.selector, address(implV2), bytes(""))
        );
        require(ok, "FAIL");
    }

    // TODO(student): After upgrade, version() == 2 and value is still UPDATED_VALUE.
    function _assertUpgradeState(UUPSBoxV2 boxV2) internal view {
        require(boxV2.version() == 2, "TODO: version should be 2");
        console.log("pass 5-1");
        require(boxV2.value() == UPDATED_VALUE, "TODO: state must be preserved");
        console.log("pass 5-2");
    }

    // TODO(student): increment() should be newly available in V2 and change value to UPDATED_VALUE + 1.
    function _assertIncrement(UUPSBoxV2 boxV2) internal {
        (bool ok,) = address(boxV2).call(abi.encodeCall(UUPSBoxV1.setValue, (UPDATED_VALUE+1)));
        require(boxV2.value() == UPDATED_VALUE + 1, "TODO: increment path");
    }
}
