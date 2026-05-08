/*
Phần A
Flow xử lý
										Nhận Patient_ID + Dept_ID
												↓
										Kiểm tra Dept_ID tồn tại?
												↓
										Kiểm tra bệnh nhân đã Completed?
												↓
										Gọi Procedure phụ tìm giường trống
												↓
											Có giường?
					   ↓ Yes                					↓ No
					Giải phóng giường cũ     				Báo hết giường
					Gán giường mới
					Trả kết quả thành công
					Thiết kế giao tiếp
					Procedure Master
					IN → nhận patient_id, dept_id
					OUT → trả bed_id mới, message
					Procedure phụ
					dùng OUT p_bed_id
					Master gọi Procedure phụ để nhận giường trống
Phần B
Procedure phụ — tìm giường trống
*/

USE RikkeiClinicDB;
DELIMITER //

CREATE PROCEDURE FindEmptyBed(
    IN p_dept_id INT,
    OUT p_bed_id INT
)
BEGIN

    SELECT bed_id
    INTO p_bed_id
    FROM Beds
    WHERE dept_id = p_dept_id
      AND patient_id IS NULL
    LIMIT 1;

END //

DELIMITER ;
Procedure Master
DELIMITER //

CREATE PROCEDURE TransferPatientBed(
    IN p_patient_id INT,
    IN p_new_dept_id INT,
    OUT p_new_bed_id INT,
    OUT p_message VARCHAR(100)
)
BEGIN

    DECLARE v_old_bed INT;
    DECLARE v_count INT;
    DECLARE v_status VARCHAR(20);
    DECLARE v_dept_name VARCHAR(100);

    -- Kiểm tra khoa tồn tại
    SELECT COUNT(*)
    INTO v_count
    FROM Departments
    WHERE dept_id = p_new_dept_id;

    IF v_count = 0 THEN
    
        SET p_message = 'Khoa không tồn tại';
        SET p_new_bed_id = NULL;

    ELSE

        -- Kiểm tra hồ sơ completed
        SELECT status
        INTO v_status
        FROM Appointments
        WHERE patient_id = p_patient_id
        LIMIT 1;

        IF v_status = 'Completed' THEN
        
            SET p_message = 'Từ chối: Bệnh nhân đã xuất viện';
            SET p_new_bed_id = NULL;

        ELSE

            -- Gọi procedure phụ
            CALL FindEmptyBed(p_new_dept_id, p_new_bed_id);

            -- Hết giường
            IF p_new_bed_id IS NULL THEN
            
                SELECT dept_name
                INTO v_dept_name
                FROM Departments
                WHERE dept_id = p_new_dept_id;

                SET p_message = CONCAT(
                    'Từ chối: Khoa ',
                    v_dept_name,
                    ' đã hết giường'
                );

            ELSE

                -- Giường cũ
                SELECT bed_id
                INTO v_old_bed
                FROM Beds
                WHERE patient_id = p_patient_id;

                -- Giải phóng giường cũ
                UPDATE Beds
                SET patient_id = NULL
                WHERE bed_id = v_old_bed;

                -- Gán giường mới
                UPDATE Beds
                SET patient_id = p_patient_id
                WHERE bed_id = p_new_bed_id;

                SET p_message = 'Chuyển giường thành công';

            END IF;

        END IF;

    END IF;

END //

DELIMITER ;

-- Chuyển thành công
CALL TransferPatientBed(1,2,@bed,@msg);
SELECT @bed,@msg;
-- Hết giường
CALL TransferPatientBed(1,3,@bed,@msg);
SELECT @bed,@msg;
-- Bệnh nhân đã Completed
CALL TransferPatientBed(2,1,@bed,@msg);
SELECT @bed,@msg;
-- Dept_ID không tồn tại
CALL TransferPatientBed(1,999,@bed,@msg);
SELECT @bed,@msg;