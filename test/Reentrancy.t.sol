// SPDX-License-Identifier: LGPL-3.0-only
pragma solidity 0.8.24;
import {console} from "forge-std/console.sol";
import {Test} from "forge-std/Test.sol";
import {VulnerableBank} from "../src/VulnerableBank.sol";
import {SafeBank} from "../src/SafeBank.sol";
import {Attacker} from "../src/Attacker.sol";

contract ReentrancyTest is Test {
    VulnerableBank public vulnerableBank;
    SafeBank public safeBank;
    address public admin = address(0x1);

    // Otro usuario legítimo que también tiene fondos en el banco,
    // para que haya algo que "robar" además del propio depósito del atacante
    address public victim = address(0x3);

    function setUp() public {
        vulnerableBank = new VulnerableBank(10 ether, admin);
        safeBank = new SafeBank(10 ether, admin);

        // La víctima deposita fondos legítimos en ambos bancos
        vm.deal(victim, 5 ether);
        vm.prank(victim);
        vulnerableBank.depositEther{value: 5 ether}();

        vm.deal(victim, 5 ether);
        vm.prank(victim);
        safeBank.depositEther{value: 5 ether}();
    }

    function test_ReentrancyDrainsVulnerableBank() public {
        Attacker attacker = new Attacker(address(vulnerableBank));

        uint256 attackerStartBalance = address(attacker).balance;
        uint256 bankStartBalance = address(vulnerableBank).balance;

        // El atacante deposita 1 ETH y desata el ataque
        vm.deal(address(this), 1 ether);
        attacker.attack{value: 1 ether}();

        // El banco quedó en 0 (o casi), drenado por reentrancy
        assertEq(address(vulnerableBank).balance, 0);

        // El atacante terminó con más de lo que puso (1 ETH inicial)
        assertGt(address(attacker).balance, 1 ether);

        console.log("Banco antes del ataque:", bankStartBalance);
        console.log("Banco despues del ataque:", address(vulnerableBank).balance);
        console.log("Atacante obtuvo:", address(attacker).balance - attackerStartBalance);
    }

    function test_ReentrancyFailsAgainstSafeBank() public {
        Attacker attacker = new Attacker(address(safeBank));

        vm.deal(address(this), 1 ether);
        attacker.attack{value: 1 ether}();

        // SafeBank solo permite retirar lo que el atacante depositó, nada más.
        // El balance del banco se reduce exactamente por esa cantidad.
        assertEq(address(safeBank).balance, 5 ether); // se mantienen los fondos de la víctima
        assertEq(address(attacker).balance, 1 ether); // el atacante solo recupera lo suyo
    }
}