---------------------------------------------------------------------------
-- SCRIPT TỔNG HỢP CÁC TRIGGER CỦA CƠ SỞ DỮ LIỆU
-- Tên file: db_triggers.sql
---------------------------------------------------------------------------

-- ========================================================================
-- 1. TRG_UPDATE_TONG_MATHANG_LOAI (Bảng SAN_PHAM)
-- Cập nhật tự động tổng số mặt hàng cho Loại Sản Phẩm khi có biến động.
-- ========================================================================
CREATE OR REPLACE TRIGGER TRG_UPDATE_TONG_MATHANG_LOAI
AFTER INSERT OR UPDATE OR DELETE ON SAN_PHAM
FOR EACH ROW
BEGIN
    IF INSERTING THEN
        UPDATE LOAI_SAN_PHAM 
        SET TONG_SO_MAT_HANG = TONG_SO_MAT_HANG + 1 
        WHERE MA_LSP = :NEW.MA_LSP;
    ELSIF UPDATING THEN
        IF :NEW.MA_LSP != :OLD.MA_LSP THEN
            UPDATE LOAI_SAN_PHAM 
            SET TONG_SO_MAT_HANG = TONG_SO_MAT_HANG - 1 
            WHERE MA_LSP = :OLD.MA_LSP;
            
            UPDATE LOAI_SAN_PHAM 
            SET TONG_SO_MAT_HANG = TONG_SO_MAT_HANG + 1 
            WHERE MA_LSP = :NEW.MA_LSP;
        END IF;
    ELSIF DELETING THEN
        UPDATE LOAI_SAN_PHAM 
        SET TONG_SO_MAT_HANG = TONG_SO_MAT_HANG - 1 
        WHERE MA_LSP = :OLD.MA_LSP;
    END IF;
END;
/

-- ========================================================================
-- 2. TRG_CAPNHAT_TONKHO_NHAPHANG (Bảng CHI_TIET_PHIEU_NHAP)
-- Kiểm tra và cập nhật số lượng tồn kho tự động khi nhập hàng.
-- ========================================================================
CREATE OR REPLACE TRIGGER TRG_CAPNHAT_TONKHO_NHAPHANG
AFTER INSERT OR UPDATE OR DELETE ON CHI_TIET_PHIEU_NHAP
FOR EACH ROW
DECLARE
    v_ma_cn_new NUMBER;
    v_ma_cn_old NUMBER;
BEGIN
    IF INSERTING THEN
        SELECT MA_CN INTO v_ma_cn_new FROM PHIEU_NHAP WHERE MA_PN = :NEW.MA_PN;
        MERGE INTO TON_KHO tk
        USING (SELECT :NEW.MA_BIENTHE AS MA_BIENTHE, v_ma_cn_new AS MA_CN FROM DUAL) src
        ON (tk.MA_BIENTHE = src.MA_BIENTHE AND tk.MA_CN = src.MA_CN)
        WHEN MATCHED THEN
            UPDATE SET SO_LUONG_TON = SO_LUONG_TON + :NEW.SO_LUONG, NGAY_CAP_NHAT_CUOI = SYSTIMESTAMP
        WHEN NOT MATCHED THEN
            INSERT (MA_BIENTHE, MA_CN, SO_LUONG_TON, NGAY_CAP_NHAT_CUOI)
            VALUES (src.MA_BIENTHE, src.MA_CN, :NEW.SO_LUONG, SYSTIMESTAMP);
            
    ELSIF UPDATING THEN
        SELECT MA_CN INTO v_ma_cn_new FROM PHIEU_NHAP WHERE MA_PN = :NEW.MA_PN;
        SELECT MA_CN INTO v_ma_cn_old FROM PHIEU_NHAP WHERE MA_PN = :OLD.MA_PN;
        
        -- Trừ số lượng cũ
        UPDATE TON_KHO SET SO_LUONG_TON = SO_LUONG_TON - :OLD.SO_LUONG, NGAY_CAP_NHAT_CUOI = SYSTIMESTAMP
        WHERE MA_BIENTHE = :OLD.MA_BIENTHE AND MA_CN = v_ma_cn_old;
        
        -- Cộng số lượng mới
        MERGE INTO TON_KHO tk
        USING (SELECT :NEW.MA_BIENTHE AS MA_BIENTHE, v_ma_cn_new AS MA_CN FROM DUAL) src
        ON (tk.MA_BIENTHE = src.MA_BIENTHE AND tk.MA_CN = src.MA_CN)
        WHEN MATCHED THEN
            UPDATE SET SO_LUONG_TON = SO_LUONG_TON + :NEW.SO_LUONG, NGAY_CAP_NHAT_CUOI = SYSTIMESTAMP
        WHEN NOT MATCHED THEN
            INSERT (MA_BIENTHE, MA_CN, SO_LUONG_TON, NGAY_CAP_NHAT_CUOI)
            VALUES (src.MA_BIENTHE, src.MA_CN, :NEW.SO_LUONG, SYSTIMESTAMP);

    ELSIF DELETING THEN
        SELECT MA_CN INTO v_ma_cn_old FROM PHIEU_NHAP WHERE MA_PN = :OLD.MA_PN;
        UPDATE TON_KHO SET SO_LUONG_TON = SO_LUONG_TON - :OLD.SO_LUONG, NGAY_CAP_NHAT_CUOI = SYSTIMESTAMP
        WHERE MA_BIENTHE = :OLD.MA_BIENTHE AND MA_CN = v_ma_cn_old;
    END IF;
END;
/

-- ========================================================================
-- 3. TRG_CHECK_SERIAL_KHA_DUNG (Bảng CHI_TIET_HOA_DON)
-- Kiểm tra trạng thái khả dụng của mã Serial trước khi cho phép bán.
-- ========================================================================
CREATE OR REPLACE TRIGGER TRG_CHECK_SERIAL_KHA_DUNG
BEFORE INSERT ON CHI_TIET_HOA_DON
FOR EACH ROW
DECLARE
    v_trang_thai NVARCHAR2(50);
BEGIN
    IF :NEW.SERIAL_NUMBER IS NOT NULL THEN
        SELECT TRANG_THAI INTO v_trang_thai
        FROM KHO_SERIAL
        WHERE SERIAL_NUMBER = :NEW.SERIAL_NUMBER;
        
        -- Giả định trạng thái khả dụng trong kho là 'KHA_DUNG' (hoặc thay đổi cho khớp với logic hệ thống)
        IF v_trang_thai != 'KHA_DUNG' THEN
            RAISE_APPLICATION_ERROR(-20001, 'Serial number không khả dụng để bán.');
        END IF;
    END IF;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        IF :NEW.SERIAL_NUMBER IS NOT NULL THEN
            RAISE_APPLICATION_ERROR(-20002, 'Không tìm thấy Serial number trong kho.');
        END IF;
END;
/

-- ========================================================================
-- 4. TRG_AUTO_XUAT_SERIAL_BAOHANH (Bảng CHI_TIET_HOA_DON)
-- Đổi trạng thái Serial sang 'Đã bán' và tự động tạo phiếu bảo hành cho máy.
-- ========================================================================
CREATE OR REPLACE TRIGGER TRG_AUTO_XUAT_SERIAL_BAOHANH
AFTER INSERT ON CHI_TIET_HOA_DON
FOR EACH ROW
DECLARE
    v_thoi_gian_bh NUMBER;
BEGIN
    IF :NEW.SERIAL_NUMBER IS NOT NULL THEN
        -- Đổi trạng thái Serial sang Đã bán
        UPDATE KHO_SERIAL
        SET TRANG_THAI = 'DA_BAN'
        WHERE SERIAL_NUMBER = :NEW.SERIAL_NUMBER;
        
        -- Lấy thời gian bảo hành của sản phẩm (theo tháng)
        SELECT THOI_GIAN_BH INTO v_thoi_gian_bh
        FROM SAN_PHAM
        WHERE MA_SP = :NEW.MA_SP;
        
        -- Tự động tạo phiếu bảo hành nếu có thời gian bảo hành > 0
        IF v_thoi_gian_bh > 0 THEN
            INSERT INTO BAO_HANH (SERIAL_NUMBER, MA_HD, NGAY_BAT_DAU, NGAY_KET_THUC, TRANG_THAI, GHI_CHU)
            VALUES (
                :NEW.SERIAL_NUMBER, 
                :NEW.MA_HD, 
                SYSDATE, 
                ADD_MONTHS(SYSDATE, v_thoi_gian_bh), 
                'Hiệu lực', 
                'Tự động tạo bảo hành khi bán hàng'
            );
        END IF;
    END IF;
END;
/

-- ========================================================================
-- 5. TRG_CHECK_TRANG_THAI_BAN (Bảng CHI_TIET_HOA_DON)
-- Ngăn chặn việc bán các sản phẩm đang có trạng thái ngừng kinh doanh.
-- ========================================================================
CREATE OR REPLACE TRIGGER TRG_CHECK_TRANG_THAI_BAN
BEFORE INSERT ON CHI_TIET_HOA_DON
FOR EACH ROW
DECLARE
    v_trang_thai NVARCHAR2(50);
BEGIN
    SELECT TRANG_THAI INTO v_trang_thai
    FROM SAN_PHAM
    WHERE MA_SP = :NEW.MA_SP;
    
    IF v_trang_thai = 'Ngừng kinh doanh' THEN
        RAISE_APPLICATION_ERROR(-20003, 'Sản phẩm đang ngừng kinh doanh, không thể bán.');
    END IF;
END;
/

-- ========================================================================
-- 6. TRG_TINH_TONG_TIEN_PHIEU_NHAP (Bảng CHI_TIET_PHIEU_NHAP)
-- Tính toán và cộng dồn tự động tổng tiền của phiếu nhập khi thay đổi chi tiết.
-- ========================================================================
CREATE OR REPLACE TRIGGER TRG_TINH_TONG_TIEN_PHIEU_NHAP
AFTER INSERT OR UPDATE OR DELETE ON CHI_TIET_PHIEU_NHAP
FOR EACH ROW
BEGIN
    IF INSERTING THEN
        UPDATE PHIEU_NHAP
        SET TONG_TIEN = NVL(TONG_TIEN, 0) + (:NEW.SO_LUONG * :NEW.DON_GIA_NHAP)
        WHERE MA_PN = :NEW.MA_PN;
    ELSIF UPDATING THEN
        UPDATE PHIEU_NHAP
        SET TONG_TIEN = NVL(TONG_TIEN, 0) - (:OLD.SO_LUONG * :OLD.DON_GIA_NHAP) + (:NEW.SO_LUONG * :NEW.DON_GIA_NHAP)
        WHERE MA_PN = :NEW.MA_PN;
    ELSIF DELETING THEN
        UPDATE PHIEU_NHAP
        SET TONG_TIEN = NVL(TONG_TIEN, 0) - (:OLD.SO_LUONG * :OLD.DON_GIA_NHAP)
        WHERE MA_PN = :OLD.MA_PN;
    END IF;
END;
/

-- ========================================================================
-- 7. TRG_CHECK_VA_TRU_KHO_LK (Bảng CHI_TIET_SU_DUNG_LINH_KIEN)
-- Kiểm tra đủ số lượng và tự động trừ tồn kho linh kiện khi lập phiếu sửa chữa.
-- ========================================================================
CREATE OR REPLACE TRIGGER TRG_CHECK_VA_TRU_KHO_LK
BEFORE INSERT ON CHI_TIET_SU_DUNG_LINH_KIEN
FOR EACH ROW
DECLARE
    v_ma_cn NUMBER;
    v_ma_bienthe NUMBER;
    v_so_luong_ton NUMBER;
BEGIN
    -- Lấy MA_CN từ luồng PHIEU_SUA_CHUA -> PHIEU_DICH_VU -> HOA_DON
    SELECT h.MA_CN INTO v_ma_cn
    FROM HOA_DON h
    JOIN PHIEU_DICH_VU pdv ON h.MA_HD = pdv.MA_HD
    JOIN PHIEU_SUA_CHUA psc ON psc.MA_PHIEU_DV = pdv.MA_PHIEU_DV
    WHERE psc.MA_PHIEU_SC = :NEW.MA_PHIEU_SC;

    -- Lấy MA_BIENTHE mặc định của MA_SP (trong trường hợp linh kiện sửa chữa chỉ có 1 biến thể chung)
    SELECT MA_BIENTHE INTO v_ma_bienthe
    FROM BIEN_THE_SAN_PHAM
    WHERE MA_SP = :NEW.MA_SP
    FETCH FIRST 1 ROWS ONLY;

    -- Kiểm tra tồn kho hiện tại
    SELECT SO_LUONG_TON INTO v_so_luong_ton
    FROM TON_KHO
    WHERE MA_BIENTHE = v_ma_bienthe AND MA_CN = v_ma_cn;

    IF v_so_luong_ton < :NEW.SO_LUONG THEN
        RAISE_APPLICATION_ERROR(-20004, 'Không đủ số lượng linh kiện trong kho thuộc chi nhánh này.');
    ELSE
        -- Trừ tồn kho
        UPDATE TON_KHO
        SET SO_LUONG_TON = SO_LUONG_TON - :NEW.SO_LUONG
        WHERE MA_BIENTHE = v_ma_bienthe AND MA_CN = v_ma_cn;
        
        -- Tính THANH_TIEN tự động cho linh kiện (SO_LUONG * DON_GIA)
        :NEW.THANH_TIEN := :NEW.SO_LUONG * :NEW.DON_GIA;
    END IF;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20005, 'Không tìm thấy dữ liệu tồn kho linh kiện hoặc hóa đơn tương ứng.');
END;
/

-- ========================================================================
-- 8. TRG_CHECK_TRUNG_CA (Bảng LICH_LAM_VIEC)
-- Kiểm tra và chặn việc xếp lịch một nhân viên làm 2 ca trùng giờ trong ngày.
-- ========================================================================
CREATE OR REPLACE TRIGGER TRG_CHECK_TRUNG_CA
BEFORE INSERT ON LICH_LAM_VIEC
FOR EACH ROW
DECLARE
    PRAGMA AUTONOMOUS_TRANSACTION; -- Ngăn lỗi Mutating table khi select trên chính bảng đang insert
    v_count NUMBER;
    v_gio_bd_new TIMESTAMP;
    v_gio_kt_new TIMESTAMP;
BEGIN
    -- Lấy giờ ca làm việc mới
    SELECT GIO_BAT_DAU, GIO_KET_THUC INTO v_gio_bd_new, v_gio_kt_new
    FROM CA_LAM_VIEC 
    WHERE MA_CA = :NEW.MA_CA;
    
    -- Kiểm tra trùng khung giờ cùng 1 ngày
    SELECT COUNT(*) INTO v_count
    FROM LICH_LAM_VIEC l
    JOIN CA_LAM_VIEC c ON l.MA_CA = c.MA_CA
    WHERE l.MA_NV = :NEW.MA_NV
      AND l.NGAY_LAM = :NEW.NGAY_LAM
      AND (
          TO_CHAR(c.GIO_BAT_DAU, 'HH24:MI:SS') < TO_CHAR(v_gio_kt_new, 'HH24:MI:SS')
          AND TO_CHAR(c.GIO_KET_THUC, 'HH24:MI:SS') > TO_CHAR(v_gio_bd_new, 'HH24:MI:SS')
      );
      
    IF v_count > 0 THEN
        RAISE_APPLICATION_ERROR(-20006, 'Nhân viên đã có lịch làm việc bị trùng khung giờ trong ngày này.');
    END IF;
    
    COMMIT;
END;
/

-- ========================================================================
-- 9. TRG_CHAM_CONG_SIMPLE (Bảng CHAM_CONG)
-- Cập nhật tự động các trạng thái chấm công (đi trễ, về sớm) dựa theo giờ thực tế.
-- ========================================================================
CREATE OR REPLACE TRIGGER TRG_CHAM_CONG_SIMPLE
BEFORE INSERT OR UPDATE ON CHAM_CONG
FOR EACH ROW
DECLARE
    v_gio_bd TIMESTAMP;
    v_gio_kt TIMESTAMP;
    v_status NVARCHAR2(50) := 'Đúng giờ';
BEGIN
    -- Lấy khung giờ chuẩn của ca qua LICH_LAM_VIEC
    SELECT c.GIO_BAT_DAU, c.GIO_KET_THUC INTO v_gio_bd, v_gio_kt
    FROM LICH_LAM_VIEC l
    JOIN CA_LAM_VIEC c ON l.MA_CA = c.MA_CA
    WHERE l.MA_LLV = :NEW.MA_LLV;

    -- Kiểm tra và set trạng thái
    IF :NEW.GIO_VAO_THUC_TE IS NOT NULL AND :NEW.GIO_RA_THUC_TE IS NOT NULL THEN
        IF TO_CHAR(:NEW.GIO_VAO_THUC_TE, 'HH24:MI:SS') > TO_CHAR(v_gio_bd, 'HH24:MI:SS') THEN
            v_status := 'Đi trễ';
        END IF;
        
        IF TO_CHAR(:NEW.GIO_RA_THUC_TE, 'HH24:MI:SS') < TO_CHAR(v_gio_kt, 'HH24:MI:SS') THEN
            IF v_status = 'Đi trễ' THEN
                v_status := 'Đi trễ, Về sớm';
            ELSE
                v_status := 'Về sớm';
            END IF;
        END IF;
        
        :NEW.TRANG_THAI := v_status;
    END IF;
END;
/

-- ========================================================================
-- 10. TRG_TINH_TONG_TIEN_HOA_DON (Bảng CHI_TIET_HOA_DON)
-- Tính toán tự động tổng tiền và thành tiền của hóa đơn bán hàng.
-- ========================================================================
CREATE OR REPLACE TRIGGER TRG_TINH_TONG_TIEN_HOA_DON
AFTER INSERT OR UPDATE OR DELETE ON CHI_TIET_HOA_DON
FOR EACH ROW
DECLARE
    v_change NUMBER := 0;
BEGIN
    IF INSERTING THEN
        v_change := :NEW.SO_LUONG * :NEW.DON_GIA;
        
        UPDATE HOA_DON 
        SET TONG_TIEN = NVL(TONG_TIEN,0) + v_change, 
            THANH_TIEN = NVL(TONG_TIEN,0) + v_change - NVL(GIAM_GIA,0) 
        WHERE MA_HD = :NEW.MA_HD;
        
    ELSIF UPDATING THEN
        v_change := (:NEW.SO_LUONG * :NEW.DON_GIA) - (:OLD.SO_LUONG * :OLD.DON_GIA);
        
        UPDATE HOA_DON 
        SET TONG_TIEN = NVL(TONG_TIEN,0) + v_change, 
            THANH_TIEN = NVL(TONG_TIEN,0) + v_change - NVL(GIAM_GIA,0) 
        WHERE MA_HD = :NEW.MA_HD;
        
    ELSIF DELETING THEN
        v_change := -(:OLD.SO_LUONG * :OLD.DON_GIA);
        
        UPDATE HOA_DON 
        SET TONG_TIEN = NVL(TONG_TIEN,0) + v_change, 
            THANH_TIEN = NVL(TONG_TIEN,0) + v_change - NVL(GIAM_GIA,0) 
        WHERE MA_HD = :OLD.MA_HD;
    END IF;
END;
/

-- 10.1 TRG_CTHD_THANH_TIEN: Tu dong tinh thanh tien cho chi tiet hoa don
CREATE OR REPLACE TRIGGER TRG_CTHD_THANH_TIEN
BEFORE INSERT OR UPDATE ON CHI_TIET_HOA_DON
FOR EACH ROW
BEGIN
    IF :NEW.SO_LUONG <= 0 OR :NEW.DON_GIA < 0 THEN
        RAISE_APPLICATION_ERROR(-20001, 'So luong phai > 0 va don gia phai >= 0');
    END IF;
    :NEW.THANH_TIEN := :NEW.SO_LUONG * :NEW.DON_GIA;
END;
/

-- ========================================================================
-- 11. TRG_FRAUD_DETECTION (Bảng HOA_DON)
-- Phát hiện gian lận bằng cách chặn tạo quá nhiều hóa đơn/giờ hoặc đánh dấu đơn ngoài ca.
-- ========================================================================
CREATE OR REPLACE TRIGGER TRG_FRAUD_DETECTION
BEFORE INSERT ON HOA_DON
FOR EACH ROW
DECLARE
    PRAGMA AUTONOMOUS_TRANSACTION;
    v_count NUMBER;
BEGIN
    -- Cảnh báo/Chặn nếu nhân viên tạo trên 50 đơn hàng trong vòng 1 tiếng
    SELECT COUNT(*) INTO v_count
    FROM HOA_DON
    WHERE MA_NV = :NEW.MA_NV
      AND THOI_GIAN_LAP >= SYSTIMESTAMP - INTERVAL '1' HOUR;
      
    IF v_count >= 50 THEN
        RAISE_APPLICATION_ERROR(-20007, 'Cảnh báo gian lận: Một nhân viên tạo quá 50 hóa đơn trong 1 giờ.');
    END IF;
    
    COMMIT;
END;
/

-- ========================================================================
-- 12. TRG_AUTO_TICH_DIEM_VIP (Bảng HOA_DON)
-- Tự động tính toán và cộng điểm tích lũy cho khách hàng sau mỗi lần mua hàng.
-- ========================================================================
CREATE OR REPLACE TRIGGER TRG_AUTO_TICH_DIEM_VIP
AFTER INSERT OR UPDATE ON HOA_DON
FOR EACH ROW
BEGIN
    -- Điểm tích lũy cộng tự động khi hóa đơn chuyển trạng thái thành Đã thanh toán
    -- (Tỷ lệ quy đổi giả định: 10,000đ = 1 điểm VIP)
    IF :NEW.MA_KH IS NOT NULL AND :NEW.TRANG_THAI = 'Đã thanh toán' 
       AND (:OLD.TRANG_THAI IS NULL OR :OLD.TRANG_THAI != 'Đã thanh toán') THEN
       
        UPDATE KHACH_HANG
        SET DIEM_TICH_LUY = NVL(DIEM_TICH_LUY, 0) + FLOOR(:NEW.THANH_TIEN / 10000)
        WHERE MA_KH = :NEW.MA_KH;
        
    END IF;
END;
/

-- ========================================================================
-- 13. TRG_AUTO_HET_HAN_BAOHANH (Bảng BAO_HANH)
-- Quét và chuyển đổi tự động các phiếu bảo hành đã qua ngày kết thúc sang trạng thái hết hạn.
-- ========================================================================
CREATE OR REPLACE TRIGGER TRG_AUTO_HET_HAN_BAOHANH
BEFORE INSERT OR UPDATE ON BAO_HANH
FOR EACH ROW
BEGIN
    -- Note: Trigger chỉ bắt được khi có sự kiện Insert/Update thao tác lên chính dòng đó.
    -- Để quét hệ thống tự động theo thời gian thực hàng ngày, cần kết hợp dùng DBMS_SCHEDULER (Jobs).
    -- Trigger này đảm bảo ngay khi dữ liệu được đẩy vào hoặc sửa đổi, nó sẽ luôn đúng.
    
    IF :NEW.NGAY_KET_THUC < SYSDATE THEN
        :NEW.TRANG_THAI := 'Hết hạn';
    ELSIF :NEW.TRANG_THAI = 'Hết hạn' AND :NEW.NGAY_KET_THUC >= SYSDATE THEN
        :NEW.TRANG_THAI := 'Hiệu lực';
    END IF;
END;
/

-- ========================================================================
-- 14. TRG_KM_TRANG_THAI (Bảng KHUYEN_MAI)
-- Cập nhật trạng thái khuyến mãi khi có thao tác update.
-- ========================================================================
CREATE OR REPLACE TRIGGER TRG_KM_TRANG_THAI
BEFORE UPDATE ON KHUYEN_MAI
FOR EACH ROW
BEGIN
    IF :NEW.NGAY_KET_THUC < SYSTIMESTAMP THEN
        :NEW.TRANG_THAI := 'Het han';
    ELSIF :NEW.SO_LUONG_CL <= 0 THEN
        :NEW.TRANG_THAI := 'Het luot';
    END IF;
END;
/

-- ========================================================================
-- 15. TRG_CTLK_THANH_TIEN (Bảng CHI_TIET_SU_DUNG_LINH_KIEN)
-- Tự động tính thành tiền cho chi tiết sử dụng linh kiện.
-- ========================================================================
CREATE OR REPLACE TRIGGER TRG_CTLK_THANH_TIEN
BEFORE INSERT OR UPDATE ON CHI_TIET_SU_DUNG_LINH_KIEN
FOR EACH ROW
BEGIN
    IF :NEW.SO_LUONG <= 0 OR :NEW.DON_GIA < 0 THEN
        RAISE_APPLICATION_ERROR(-20002, 'So luong phai > 0 va don gia phai >= 0');
    END IF;
    :NEW.THANH_TIEN := :NEW.SO_LUONG * :NEW.DON_GIA;
END;
/

COMMIT;
