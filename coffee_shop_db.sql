USE coffee_shop_db;

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS Orders, Menu_Items, Employees, Ingredients, Customers, Branches;
SET FOREIGN_KEY_CHECKS = 1;

CREATE TABLE Branches (
    branchID INT PRIMARY KEY,
    branchName VARCHAR(50) NOT NULL UNIQUE,
    address VARCHAR(100) NOT NULL,
    city VARCHAR(50) NOT NULL
);

CREATE TABLE Employees (
    empID INT PRIMARY KEY,
    empName VARCHAR(50) NOT NULL,
    role VARCHAR(30) NOT NULL,
    phone VARCHAR(20),
    salary DECIMAL(10,2),
    branchID INT,
    CONSTRAINT Employees_branch_fk FOREIGN KEY (branchID) REFERENCES Branches(branchID)
);

CREATE TABLE Menu_Items (
    itemID INT PRIMARY KEY,
    itemName VARCHAR(50) NOT NULL,
    category VARCHAR(30) NOT NULL,
    price DECIMAL(8,2) NOT NULL,
    branchID INT,
    CONSTRAINT Menu_Items_branch_fk FOREIGN KEY (branchID) REFERENCES Branches(branchID)
);

CREATE TABLE Ingredients (
    ingredientID INT PRIMARY KEY,
    ingredientName VARCHAR(50) NOT NULL UNIQUE,
    unit VARCHAR(20) NOT NULL,
    stockQty DECIMAL(10,2) NOT NULL,
    reorderLevel DECIMAL(10,2) NOT NULL
);

CREATE TABLE Customers (
    customerID INT PRIMARY KEY,
    customerName VARCHAR(50) NOT NULL,
    phone VARCHAR(20) UNIQUE,
    loyaltyPoints INT DEFAULT 0
);

CREATE TABLE Orders (
    orderID INT PRIMARY KEY,
    orderDate DATE NOT NULL,
    totalAmount DECIMAL(10,2) NOT NULL,
    customerID INT,
    empID INT,
    CONSTRAINT Orders_customer_fk FOREIGN KEY (customerID) REFERENCES Customers(customerID),
    CONSTRAINT Orders_emp_fk FOREIGN KEY (empID) REFERENCES Employees(empID)
);

DROP PROCEDURE IF EXISTS BranchesInsert;
DELIMITER //
CREATE PROCEDURE BranchesInsert (
    IN p_branchID INT,
    IN p_branchName VARCHAR(50),
    IN p_address VARCHAR(100),
    IN p_city VARCHAR(50)
)
BEGIN
    INSERT INTO Branches (branchID, branchName, address, city)
    VALUES (p_branchID, p_branchName, p_address, p_city);
    SELECT CONCAT('RECORD OF ', p_branchName, ' INSERTED SUCCESSFULLY....!') AS Message;
END //
DELIMITER ;

CALL BranchesInsert(1, 'Abha Mountain Branch', 'King Fahd Road', 'Abha');
CALL BranchesInsert(4, 'Riyadh Olaya Branch', 'Olaya Street', 'Riyadh');

DROP PROCEDURE IF EXISTS EmployeesInsert;
DELIMITER //
CREATE PROCEDURE EmployeesInsert (
    IN p_empID INT,
    IN p_empName VARCHAR(50),
    IN p_role VARCHAR(30),
    IN p_phone VARCHAR(20),
    IN p_salary DECIMAL(10,2),
    IN p_branchID INT
)
BEGIN
    INSERT INTO Employees (empID, empName, role, phone, salary, branchID)
    VALUES (p_empID, p_empName, p_role, p_phone, p_salary, p_branchID);
    SELECT CONCAT('RECORD OF ', p_empName, ' INSERTED SUCCESSFULLY....!') AS Message;
END //
DELIMITER ;

CALL EmployeesInsert(104, 'Khalid Al-Maliki', 'Barista', '0550000457', 4500.00, 1);
CALL EmployeesInsert(105, 'Reem Al-Otaibi', 'Cashier', '0550000544', 4300.00, 4);

DROP PROCEDURE IF EXISTS MenuItemsInsert;
DELIMITER //
CREATE PROCEDURE MenuItemsInsert (
    IN p_itemID INT,
    IN p_itemName VARCHAR(50),
    IN p_category VARCHAR(30),
    IN p_price DECIMAL(8,2),
    IN p_branchID INT
)
BEGIN
    INSERT INTO Menu_Items (itemID, itemName, category, price, branchID)
    VALUES (p_itemID, p_itemName, p_category, p_price, p_branchID);
    SELECT CONCAT('RECORD OF ', p_itemName, ' INSERTED SUCCESSFULLY....!') AS Message;
END //
DELIMITER ;

CALL MenuItemsInsert(205, 'Pistachio Cheesecake', 'Desserts', 24.00, 4);

SELECT branchID, branchName, address, city FROM Branches;

SELECT itemID, itemName, category, price, branchID
FROM Menu_Items
WHERE price > 18.00;

SELECT ingredientID, ingredientName, unit, stockQty, reorderLevel
FROM Ingredients
WHERE stockQty <= reorderLevel;

SELECT o.orderID, o.orderDate, o.totalAmount, c.customerName, e.empName, b.branchName
FROM Orders o
INNER JOIN Customers c ON o.customerID = c.customerID
INNER JOIN Employees e ON o.empID = e.empID
INNER JOIN Branches b ON e.branchID = b.branchID;

SELECT COUNT(*) AS totalOrders,
       SUM(totalAmount) AS totalSales,
       AVG(totalAmount) AS averageOrderValue
FROM Orders;

UPDATE Customers
SET loyaltyPoints = loyaltyPoints + 25
WHERE customerID = 403;
SELECT customerID, customerName, loyaltyPoints FROM Customers WHERE customerID = 403;

UPDATE Menu_Items
SET price = 22.00
WHERE itemID = 202;
SELECT itemID, itemName, price FROM Menu_Items WHERE itemID = 202;

DELETE FROM Orders
WHERE orderID = 504;
SELECT * FROM Orders;

CREATE OR REPLACE VIEW orderDetailsView AS
SELECT o.orderID,
       o.orderDate,
       o.totalAmount,
       c.customerName,
       e.empName,
       b.branchName
FROM Orders o
INNER JOIN Customers c ON o.customerID = c.customerID
INNER JOIN Employees e ON o.empID = e.empID
INNER JOIN Branches b ON e.branchID = b.branchID;

DROP TRIGGER IF EXISTS preventNegativeStockTrigger;
DELIMITER //
CREATE TRIGGER preventNegativeStockTrigger
BEFORE INSERT ON Ingredients
FOR EACH ROW
BEGIN
    IF NEW.stockQty < 0 THEN
        SET NEW.stockQty = 0;
    END IF;
END //
DELIMITER ;

DROP FUNCTION IF EXISTS getBranchDetails;
DELIMITER //
CREATE FUNCTION getBranchDetails(p_branchID INT)
RETURNS VARCHAR(200)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_details VARCHAR(200);
    SELECT CONCAT('Branch: ', branchName, ' | City: ', city, ' | Address: ', address)
    INTO v_details
    FROM Branches
    WHERE branchID = p_branchID;
    RETURN IFNULL(v_details, 'Branch Not Found');
END //
DELIMITER ;

SELECT getBranchDetails(1) AS Branch_Info;

DROP PROCEDURE IF EXISTS evaluateCustomerTier;
DELIMITER //
CREATE PROCEDURE evaluateCustomerTier (IN p_customerID INT)
BEGIN
    DECLARE v_name VARCHAR(50);
    DECLARE v_points INT;
    DECLARE v_tier VARCHAR(20);

    SELECT customerName, loyaltyPoints
    INTO v_name, v_points
    FROM Customers
    WHERE customerID = p_customerID;

    IF v_points >= 120 THEN
        SET v_tier = 'VIP';
    ELSEIF v_points >= 80 THEN
        SET v_tier = 'Gold';
    ELSE
        SET v_tier = 'Regular';
    END IF;

    SELECT p_customerID AS customerID, v_name AS customerName, v_points AS loyaltyPoints, v_tier AS loyaltyTier;
END //
DELIMITER ;

CALL evaluateCustomerTier(403);
