//a) License.
// SPDX-License-Identifier: LGPL-3.0-only
//b) Solidity Version.
pragma solidity 0.8.24;

//Functions
    //1._ deposit ether
    //2._ withdraw ether

//Rules
    //1._ Multiuser
    //2._ Only can deposit ether
    //3._ User can only withdraw previously deposit ether
    //4._ Max balance = 5 ether  
    //5._ Max Balance modifiable by owner
    // User A --> Deposit (5 ether)
    // User B --> Deposit (2 ether)
    // Bank balance = 7 ether
    // User A --> Deposit (1 ether) --> Deposit (5 ether) --> withdraw (2 ether) --> Deposit (5 ether)

contract SafeBank{
    //Variable
    uint256 public maxBalance;
    address public admin;
    //asocio direcciones => con sus saldos en el diccionario userBalance
    mapping(address => uint256) public userBalance;

    //Events
    event EtherDeposit(address user_, uint256 etheramount_);
    event EtherWithdraw(address user_, uint256 etheramount_);

    //Modifiers
    modifier onlyAdmin(){
        require(msg.sender == admin, "Not allowed");
        _; //justo después de comprobar la condición, se ejecuta la función que está implementando el modificador. 
    }

    constructor(uint256 maxBalance_, address admin_){
        maxBalance = maxBalance_;
        admin = admin_;
    }

    //External Function

    //1._ Deposit
    //La función debe ser payable para recibir ether
    function depositEther() external payable {
        require(userBalance[msg.sender] + msg.value <= maxBalance, "MaxBalance Reached");
        //Lo que el usuario deposite, se va guardando en msg.value, y con += lo vamos acumulando
        //en su saldo del array. Ejemplo userBalance[ALEX] = 10 ether
        userBalance[msg.sender] += msg.value;
        //emitimos el evento para que se actualice la blockchain
        emit EtherDeposit(msg.sender, msg.value);
    }
    //2._ Withdraw
    function withdrawEther(uint256 amount_) external {
        require(amount_ <= userBalance[msg.sender],"Not enough ether");

        //CEI pattern: siempre que hagamos una interacción a una función, el orden es:
        //1._ Checks:comprobar la condición que queremos que se cumpla      2._Effects: Update del estado     3._ Interactions: transferencias, etc
        //Reentrancy Attacks: si primero transferimos el ether, y luego actualizamos el estado, estaríamos permitiendo a otro smart contract
        // con una función receive implementada que de forma recursiva vuelva a llamar a la misma función antes de actualizar el estado
        //Y continuar así hasta retirar todos los fondos del banco
        //1._ Update state
        userBalance[msg.sender] -= amount_;

        //2._ Transfer ether
        (bool success,) = msg.sender.call{value: amount_}("");
        require(success,"Transfer failed");

        emit EtherWithdraw(msg.sender, amount_);

    }
    //3._ Modify maxBalance
    //Tenemos que montar un control de acceso, es decir para que solo el owner pueda llamar a esta función (access control)
    //Le voy a aplicar mi modifier (onlyAdmin) a mi función de modifyMaxBalance
    //Porque se usan los modificadores, porque si tengo que hacer la misma validación en varias funciones diferentes, ya no 
    //tengo que estar repitiendo a cada rato la misma linea, sino solo usar la palabra del nombre de mi modificador 
    //es una muy buena práctica para que el portafolio vaya adquiriendo cierto nivel 
    function modifyMaxBalance(uint256 newMaxBalance_) external onlyAdmin{
        maxBalance = newMaxBalance_;
    }

}