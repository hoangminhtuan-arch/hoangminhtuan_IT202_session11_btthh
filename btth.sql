
CREATE DATABASE btth_ss11;
USE btth_ss11;

CREATE TABLE Patient (
    id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(255)
);

CREATE TABLE Medicines (
    id INT PRIMARY KEY,
    name VARCHAR(255),
    price DECIMAL(10,2),
    stock INT
);

CREATE TABLE sale_code (
    id INT PRIMARY KEY AUTO_INCREMENT,
    code VARCHAR(50),
    sale_percent DECIMAL(5,2)
);

CREATE TABLE Patient_Invoices (
    id INT PRIMARY KEY AUTO_INCREMENT,
    patient_id INT,
    medicines_id INT,
    quantity INT,
    total_price DECIMAL(10,2),
    sale_code VARCHAR(50),
    FOREIGN KEY (patient_id) REFERENCES Patient(id),
    FOREIGN KEY (medicines_id) REFERENCES Medicines(id)
);

CREATE TABLE Sale_code_manager (
    id INT PRIMARY KEY AUTO_INCREMENT,
    invoices_id INT,
    sale_code_id INT,
    FOREIGN KEY (invoices_id) REFERENCES Patient_Invoices(id),
    FOREIGN KEY (sale_code_id) REFERENCES sale_code(id)
);

INSERT INTO Patient (name) VALUES 
('Nguyen Van A'), 
('Tran Thi B'), 
('Le Van C');

INSERT INTO Medicines (id, name, price, stock) VALUES 
(1, 'Paracetamol', 10000, 100),
(2, 'Amoxicillin', 20000, 5),
(3, 'Vitamin C', 15000, 50);

INSERT INTO sale_code (code, sale_percent) VALUES 
('NV-RIKKEI', 50.00),
('TET2026', 10.00);

DELIMITER //
CREATE PROCEDURE check_apply_sale_code(
    IN p_code_in VARCHAR(50), 
    OUT p_percent_out DECIMAL(5,2), 
    OUT p_sale_id_out INT
)
BEGIN
    SELECT sale_percent, id 
    INTO p_percent_out, p_sale_id_out
    FROM sale_code
    WHERE code = p_code_in
    LIMIT 1;

    IF p_percent_out IS NULL THEN
        SET p_percent_out = 0;
        SET p_sale_id_out = NULL;
    END IF;
END //
DELIMITER ;

DELIMITER //
CREATE PROCEDURE ProcessPrescription(
    IN p_patient_id INT,
    IN p_medicine_id INT,
    IN p_quantity INT,
    IN p_sale_code VARCHAR(50),
    OUT p_result_msg VARCHAR(255)
)
BEGIN
    DECLARE v_stock INT;
    DECLARE v_price DECIMAL(10,2);
    DECLARE v_total DECIMAL(10,2);
    DECLARE v_sale_percent DECIMAL(5,2);
    DECLARE v_sale_id INT;
    DECLARE v_invoice_id INT;

    SELECT stock, price INTO v_stock, v_price
    FROM Medicines
    WHERE id = p_medicine_id;

    IF v_stock < p_quantity THEN
        SET p_result_msg = 'Thất bại: Kho không đủ thuốc';
    ELSE
        CALL check_apply_sale_code(p_sale_code, v_sale_percent, v_sale_id);
        SET v_total = (p_quantity * v_price) * (1 - (v_sale_percent / 100));
        UPDATE Medicines
        SET stock = stock - p_quantity
        WHERE id = p_medicine_id;

        INSERT INTO Patient_Invoices (patient_id, medicines_id, quantity, total_price, sale_code)
        VALUES (p_patient_id, p_medicine_id, p_quantity, v_total, p_sale_code);
        SET v_invoice_id = LAST_INSERT_ID();

        IF v_sale_id IS NOT NULL THEN
            INSERT INTO Sale_code_manager (invoices_id, sale_code_id)
            VALUES (v_invoice_id, v_sale_id);
        END IF;

        SET p_result_msg = 'Thành công: Đã xử lý đơn thuốc';
    END IF;
END //
DELIMITER ;

CALL ProcessPrescription(1, 1, 2, NULL, @msg_scenario_1);
SELECT @msg_scenario_1 AS Result_Scenario_1;

CALL ProcessPrescription(2, 3, 10, 'NV-RIKKEI', @msg_scenario_2);
SELECT @msg_scenario_2 AS Result_Scenario_2;

CALL ProcessPrescription(3, 2, 10, NULL, @msg_scenario_3);
SELECT @msg_scenario_3 AS Result_Scenario_3;