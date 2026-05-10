CREATE DATABASE baitapthuchanh_2;
USE baitapthuchanh_2;

CREATE TABLE products (
    product_code INT PRIMARY KEY,
    product_name VARCHAR(100),
    quantityInStock INT
);

CREATE TABLE order_items (
    order_item_id INT AUTO_INCREMENT PRIMARY KEY,
    product_code INT,
    quantity INT,

    FOREIGN KEY (product_code)
    REFERENCES products(product_code)
);


INSERT INTO products
VALUES
(1, 'Bàn phím cơ', 100),
(2, 'Chuột gaming', 50);


CREATE TABLE inventory_log (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    product_code INT,
    old_qty INT,
    new_qty INT,
    change_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    note VARCHAR(255)
);

DELIMITER //

CREATE TRIGGER tg_after_insert_order_item
AFTER INSERT ON order_items
FOR EACH ROW
BEGIN

    DECLARE v_old_qty INT;
    DECLARE v_new_qty INT;

    SELECT quantityInStock
    INTO v_old_qty
    FROM products
    WHERE product_code = NEW.product_code;

    UPDATE products
    SET quantityInStock = quantityInStock - NEW.quantity
    WHERE product_code = NEW.product_code;

    -- Lấy tồn kho mới
    SELECT quantityInStock
    INTO v_new_qty
    FROM products
    WHERE product_code = NEW.product_code;

    -- Ghi log
    INSERT INTO inventory_log(
        product_code,
        old_qty,
        new_qty,
        note
    )
    VALUES(
        NEW.product_code,
        v_old_qty,
        v_new_qty,
        'Đơn mới'
    );

END //

DELIMITER ;

DROP TRIGGER IF EXISTS tg_after_update_product;

DELIMITER //

CREATE TRIGGER tg_after_update_product
AFTER UPDATE ON products
FOR EACH ROW
BEGIN

    -- Nếu tồn kho thay đổi
    IF OLD.quantityInStock <> NEW.quantityInStock THEN

        INSERT INTO inventory_log(
            product_code,
            old_qty,
            new_qty,
            note
        )
        VALUES(
            NEW.product_code,
            OLD.quantityInStock,
            NEW.quantityInStock,
            'Cập nhật thành công'
        );

    END IF;

END //

DELIMITER ;


INSERT INTO order_items(product_code, quantity)
VALUES (1, 5);

SELECT * FROM order_items;

SELECT * FROM products;

SELECT * FROM inventory_log;

-- GIẢI THÍCH:
-- Chỉ cần 1 lệnh INSERT vào order_items:
-- -> Trigger tự động chạy ngầm
-- -> products bị trừ kho
-- -> inventory_log tự ghi lịch sử
-- Người dùng không cần viết thêm lệnh UPDATE hay INSERT khác.
-- Đây là tính "Vô hình" của Trigger.

-- NHƯỢC ĐIỂM:
-- Nếu mỗi giây có 10.000 đơn hàng:
-- -> Trigger sẽ chạy liên tục
-- -> Tăng tải CPU và I/O cho MySQL Server
-- -> Có thể gây chậm hệ thống
-- -> Dễ tạo nghẽn (bottleneck)
-- -> Khó tối ưu hiệu năng khi hệ thống lớn