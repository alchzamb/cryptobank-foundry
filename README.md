# CryptoBank — Reentrancy Attack & Defense (Foundry)

Implementation, exploitation, and defense of a classic **reentrancy** attack, built with Foundry. This project documents not just the correct security pattern, but the real process of building a working exploit — including the mistakes made along the way and why they happened.

## Context

This project is based on an original `CryptoBank.sol` contract (written in Remix during the Blockchain Accelerator program), migrated to Foundry and split into two versions for teaching purposes:

- **`SafeBank.sol`** — correctly implements the **Checks-Effects-Interactions (CEI)** pattern
- **`VulnerableBank.sol`** — intentionally vulnerable variant, where the order of operations is reversed

## The bug

```solidity
// VulnerableBank.sol — UNSAFE
function withdrawEther(uint256 amount_) external {
    require(amount_ <= userBalance[msg.sender], "Not enough ether");

    (bool success, ) = msg.sender.call{value: amount_}(""); // Interaction first
    require(success, "Transfer failed");

    unchecked {
        userBalance[msg.sender] -= amount_; // Effect happens too late
    }
}
```

By transferring ether *before* updating state, an attacker contract with a `receive()` function can recursively call `withdrawEther` again while the bank still believes it has available balance.

```solidity
// SafeBank.sol — SAFE
function withdrawEther(uint256 amount_) external {
    require(amount_ <= userBalance[msg.sender], "Not enough ether");

    userBalance[msg.sender] -= amount_; // Effect first
    (bool success, ) = msg.sender.call{value: amount_}(""); // Interaction after
    require(success, "Transfer failed");
}
```

## The exploit (`Attacker.sol`)

`Attacker.sol` simulates a malicious user:

1. Deposits 1 ETH into the target bank
2. Calls `withdrawEther(1 ether)`
3. Its `receive()` function intercepts the incoming transfer and calls `withdrawEther` again before the first call finishes

### Result against `VulnerableBank`

### Result against `SafeBank`

The same `Attacker.sol`, pointed at `SafeBank`, only manages to recover its own deposit (1 ETH). The bank keeps every other user's funds intact.

## What I learned building this (not just running it)

Getting a working exploit on Solidity 0.8.24 wasn't trivial — and the mistakes along the way ended up being more instructive than the final result:

1. **Wrong stopping condition**: my first version of `receive()` checked the *total* balance of the bank contract, not the attacker's specific balance. Against `SafeBank`, this caused a cascading revert (`Transfer failed`) instead of just cleanly stopping the attack.

2. **Solidity 0.8+'s automatic underflow protection**: even after fixing the above, the attack against `VulnerableBank` still kept reverting. The reason: as the recursive call stack "unwinds," each level tries to subtract from the attacker's `userBalance` — and since that balance never gets re-credited during the attack, a subtraction eventually attempts an underflow. Solidity ≥0.8 automatically reverts on this (unlike older versions, where the value would simply "wrap around"). I had to wrap that subtraction in an `unchecked` block inside `VulnerableBank` to faithfully replicate the historical behavior that made the **The DAO hack (2016)** possible.

This leaves an interesting takeaway: modern Solidity's built-in protections act as a *partial* mitigation even when the CEI pattern isn't followed — but they're no substitute for writing the code in the correct order.

## Tests

```bash
forge test -vv
```

| File | What it verifies |
|---|---|
| `SafeBank.t.sol` | Deposits, limits, withdrawals, access control (6 tests) |
| `Reentrancy.t.sol` | Successful exploit against `VulnerableBank`; same exploit failing against `SafeBank` (2 tests) |

## Stack

- [Foundry](https://book.getfoundry.sh/) (Forge)
- Solidity 0.8.24

## Reentrancy defenses (summary)

1. **CEI pattern** (Checks-Effects-Interactions) — update state before transferring funds
2. **OpenZeppelin's `ReentrancyGuard`** (`nonReentrant`) — complementary alternative, intentionally not implemented here to keep the focus on the pure CEI pattern