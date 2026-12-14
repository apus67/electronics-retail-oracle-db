-- ==============================================================================
-- DANH SÁCH CÁC HÀM (FUNCTIONS) HỖ TRỢ XỬ LÝ NGHIỆP VỤ 
-- ==============================================================================

-- 1. FN_TINH_TONG_HD: Tính tổng tiền hàng của hóa đơn (chưa tính giảm giá)
CREATE OR REPLACE FUNCTION FN_TINH_TONG_HD(p_ma_hd NUMBER) RETURN NUMBER IS
    v_tong_tien NUMBER := 0;
BEGIN
    SELECT NVL(SUM(THANH_TIEN), 0) INTO v_tong_tien
    FROM CHI_TIET_HOA_DON
    WHERE MA_HD = p_ma_hd;
    RETURN v_tong_tien;
END;
/

-- 2. FN_TINH_TONG_PN: Tính tổng tiền của phiếu nhập kho
CREATE OR REPLACE FUNCTION FN_TINH_TONG_PN(p_ma_pn NUMBER) RETURN NUMBER IS
    v_tong_tien NUMBER := 0;
BEGIN
    SELECT NVL(SUM(SO_LUONG * DON_GIA_NHAP), 0) INTO v_tong_tien
    FROM CHI_TIET_PHIEU_NHAP
    WHERE MA_PN = p_ma_pn;
    RETURN v_tong_tien;
END;
/

-- 3. FN_KIEM_TRA_TON_KHO: Kiểm tra biến thể tại chi nhánh cụ thể có đủ tồn kho không (1: Đủ, 0: Thiếu)
CREATE OR REPLACE FUNCTION FN_KIEM_TRA_TON_KHO(
    p_ma_bienthe NUMBER,
    p_ma_cn NUMBER,
    p_so_luong NUMBER
) RETURN NUMBER IS
    v_ton_kho NUMBER := 0;
BEGIN
    SELECT SO_LUONG_TON INTO v_ton_kho
    FROM TON_KHO
    WHERE MA_BIENTHE = p_ma_bienthe AND MA_CN = p_ma_cn;

    IF v_ton_kho >= p_so_luong THEN
        RETURN 1;
    ELSE
        RETURN 0;
    END IF;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN 0;
END;
/

-- 4. FN_KIEM_TRA_KM_HOP_LE: Kiểm tra khuyến mãi còn hiệu lực và còn lượt dùng không (1: Hợp lệ, 0: Hết/Vô hiệu)
CREATE OR REPLACE FUNCTION FN_KIEM_TRA_KM_HOP_LE(p_ma_km NUMBER) RETURN NUMBER IS
    v_trang_thai NVARCHAR2(50);
    v_ngay_bat_dau TIMESTAMP;
    v_ngay_ket_thuc TIMESTAMP;
    v_so_luong_cl NUMBER;
BEGIN
    SELECT TRANG_THAI, NGAY_BAT_DAU, NGAY_KET_THUC, SO_LUONG_CL
    INTO v_trang_thai, v_ngay_bat_dau, v_ngay_ket_thuc, v_so_luong_cl
    FROM KHUYEN_MAI
    WHERE MA_KM = p_ma_km;

    IF v_trang_thai = 'Hieu luc'
       AND SYSTIMESTAMP BETWEEN v_ngay_bat_dau AND v_ngay_ket_thuc
       AND v_so_luong_cl > 0 THEN
        RETURN 1;
    ELSE
        RETURN 0;
    END IF;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN 0;
END;
/

-- 5. FN_TINH_GIAM_GIA: Tính số tiền được giảm dựa trên loại KM (Giảm % hoặc trừ thẳng) và tổng tiền hóa đơn
CREATE OR REPLACE FUNCTION FN_TINH_GIAM_GIA(
    p_ma_km NUMBER,
    p_tong_tien NUMBER
) RETURN NUMBER IS
    v_loai_km NVARCHAR2(100);
    v_gia_tri NUMBER;
    v_giam_gia NUMBER := 0;
BEGIN
    IF p_ma_km IS NULL THEN
        RETURN 0;
    END IF;

    SELECT LKM.TEN_LOAI_KM, KM.GIA_TRI
    INTO v_loai_km, v_gia_tri
    FROM KHUYEN_MAI KM
    JOIN LOAI_KHUYEN_MAI LKM ON KM.MA_LOAI_KM = LKM.MA_LOAI_KM
    WHERE KM.MA_KM = p_ma_km;

    IF v_loai_km = 'Giam gia truc tiep' THEN
        v_giam_gia := v_gia_tri;
    ELSIF v_loai_km = 'Giam %' THEN
        v_giam_gia := FLOOR(p_tong_tien * v_gia_tri / 100);
    ELSE
        v_giam_gia := v_gia_tri;
    END IF;

    -- Đảm bảo tiền giảm không vượt quá tổng tiền
    RETURN LEAST(v_giam_gia, p_tong_tien);
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN 0;
END;
/

-- 6. FN_TINH_DIEM_TICH_LUY: Tính số điểm tích lũy nhận được từ số tiền thanh toán (VD: 1.000 VNĐ = 1 điểm)
CREATE OR REPLACE FUNCTION FN_TINH_DIEM_TICH_LUY(p_thanh_tien NUMBER) RETURN NUMBER IS
BEGIN
    RETURN FLOOR(p_thanh_tien / 1000);
END;
/

-- 7. FN_LAY_TEN_NHAN_VIEN: Lấy nhanh họ tên của nhân viên dựa theo mã (Dùng để hiển thị nhanh trên UI)
CREATE OR REPLACE FUNCTION FN_LAY_TEN_NHAN_VIEN(p_ma_nv NUMBER) RETURN NVARCHAR2 IS
    v_ho_ten NVARCHAR2(100);
BEGIN
    SELECT HO_TEN INTO v_ho_ten
    FROM NHAN_VIEN
    WHERE MA_NV = p_ma_nv;
    RETURN v_ho_ten;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN N'Không xác định';
END;
/

-- 8. FN_KIEM_TRA_TRANG_THAI_BAO_HANH: Kiểm tra nhanh trạng thái bảo hành của một thiết bị qua số Serial
CREATE OR REPLACE FUNCTION FN_KIEM_TRA_TRANG_THAI_BAO_HANH(p_serial_number VARCHAR2) RETURN NVARCHAR2 IS
    v_trang_thai NVARCHAR2(50);
BEGIN
    SELECT TRANG_THAI INTO v_trang_thai
    FROM BAO_HANH
    WHERE SERIAL_NUMBER = p_serial_number;
    
    RETURN v_trang_thai;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN N'Không tìm thấy bảo hành';
END;
/
