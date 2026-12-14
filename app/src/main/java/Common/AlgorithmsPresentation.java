// === 5.6.1. THUẬT TOÁN THÊM ===

// 1. Tạo Class Model SanPham
package Model;

public class SanPham {
    private int maSp;
    private int maLsp;
    private String tenSp;
    private String donViTinh;
    private double giaBan;
    private int thoiGianBh;
    private String hinhAnh;
    private int coQuanLySerial;
    private String trangThai;
    private int soLuongDaBan;
    private String moTa;

    public SanPham() {}

    public SanPham(int maSp, int maLsp, String tenSp, String donViTinh, double giaBan, int thoiGianBh, String hinhAnh, int coQuanLySerial, String trangThai, int soLuongDaBan, String moTa) {
        this.maSp = maSp;
        this.maLsp = maLsp;
        this.tenSp = tenSp;
        this.donViTinh = donViTinh;
        this.giaBan = giaBan;
        this.thoiGianBh = thoiGianBh;
        this.hinhAnh = hinhAnh;
        this.coQuanLySerial = coQuanLySerial;
        this.trangThai = trangThai;
        this.soLuongDaBan = soLuongDaBan;
        this.moTa = moTa;
    }

    public int getMaSp() { return maSp; }
    public void setMaSp(int maSp) { this.maSp = maSp; }
    public int getMaLsp() { return maLsp; }
    public void setMaLsp(int maLsp) { this.maLsp = maLsp; }
    public String getTenSp() { return tenSp; }
    public void setTenSp(String tenSp) { this.tenSp = tenSp; }
    public double getGiaBan() { return giaBan; }
    public void setGiaBan(double giaBan) { this.giaBan = giaBan; }
    public String getTrangThai() { return trangThai; }
    public void setTrangThai(String trangThai) { this.trangThai = trangThai; }
    public int getCoQuanLySerial() { return coQuanLySerial; }
    public void setCoQuanLySerial(int coQuanLySerial) { this.coQuanLySerial = coQuanLySerial; }
    public String getDonViTinh() { return donViTinh; }
    public void setDonViTinh(String donViTinh) { this.donViTinh = donViTinh; }
    public String getMoTa() { return moTa; }
    public void setMoTa(String moTa) { this.moTa = moTa; }
    public int getSoLuongDaBan() { return soLuongDaBan; }
    public void setSoLuongDaBan(int soLuongDaBan) { this.soLuongDaBan = soLuongDaBan; }
}

// ===

// 2. Tạo Class Model BienTheSanPham
package Model;

public class BienTheSanPham {
    private int maBienThe;
    private int maSp;
    private String tenBienThe;
    private double giaBan;
    private String trangThai;

    public BienTheSanPham() {}

    public BienTheSanPham(int maBienThe, int maSp, String tenBienThe, double giaBan, String trangThai) {
        this.maBienThe = maBienThe;
        this.maSp = maSp;
        this.tenBienThe = tenBienThe;
        this.giaBan = giaBan;
        this.trangThai = trangThai;
    }

    public int getMaBienThe() { return maBienThe; }
    public void setMaBienThe(int maBienThe) { this.maBienThe = maBienThe; }
    public int getMaSp() { return maSp; }
    public void setMaSp(int maSp) { this.maSp = maSp; }
    public String getTenBienThe() { return tenBienThe; }
    public void setTenBienThe(String tenBienThe) { this.tenBienThe = tenBienThe; }
    public double getGiaBan() { return giaBan; }
    public void setGiaBan(double giaBan) { this.giaBan = giaBan; }
    public String getTrangThai() { return trangThai; }
    public void setTrangThai(String trangThai) { this.trangThai = trangThai; }
}

// ===

// 3. Tạo lớp DAO kết nối tương tác CSDL SanPhamDAO
package Controller;

import ConnectDB.ConnectionUtils;
import Model.SanPham;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;

public class SanPhamDAO {
    // DAO chịu trách nhiệm giao tiếp dữ liệu sản phẩm với cơ sở dữ liệu Oracle
}

// ===

// 4. Thiết lập kết nối và tắt Auto-Commit để bắt đầu Transaction
Connection con = null;
try {
    con = ConnectionUtils.getMyConnection();
    con.setAutoCommit(false);
} catch (Exception ex) {
    ex.printStackTrace();
}

// ===

// 5. Khởi tạo SQL thêm sản phẩm mới và lấy khóa tự tăng (Generated Keys)
String sqlSp = "INSERT INTO SAN_PHAM (MA_LSP, TEN_SP, TRANG_THAI, SO_LUONG_DA_BAN, DON_VI_TINH, MO_TA, CO_QUAN_LY_SERIAL) VALUES (?, ?, ?, ?, ?, ?, ?)";
PreparedStatement psSp = con.prepareStatement(sqlSp, new String[]{"MA_SP"});

// ===

// 6. Thực thi INSERT sản phẩm và kiểm tra kết quả khóa chính
psSp.setInt(1, sp.getMaLsp());
psSp.setString(2, sp.getTenSp());
psSp.setString(3, sp.getTrangThai());
psSp.setInt(4, sp.getSoLuongDaBan());
psSp.setString(5, sp.getDonViTinh());
psSp.setString(6, sp.getMoTa());
psSp.setInt(7, sp.getCoQuanLySerial());
psSp.executeUpdate();

int maSp = -1;
try (ResultSet rs = psSp.getGeneratedKeys()) {
    if (rs.next()) {
        maSp = rs.getInt(1);
    }
}
if (maSp == -1) {
    con.rollback();
    return false;
}

// ===

// 7. Thêm biến thể mặc định liên kết với sản phẩm vừa tạo
String sqlBt = "INSERT INTO BIEN_THE_SAN_PHAM (MA_SP, TEN_BIENTHE, GIA_BAN, TRANG_THAI) VALUES (?, ?, ?, ?)";
try (PreparedStatement psBt = con.prepareStatement(sqlBt)) {
    psBt.setInt(1, maSp);
    psBt.setString(2, sp.getTenSp() + " default");
    psBt.setDouble(3, giaBan);
    psBt.setString(4, sp.getTrangThai());
    psBt.executeUpdate();
}

// ===

// 8. Commit Transaction thành công và giải phóng tài nguyên
con.commit();
return true;

// ===

// 9. Thiết kế giao diện thêm sản phẩm Swing Panel
package View.Admin.Product;

import Controller.SanPhamDAO;
import Model.SanPham;
import javax.swing.*;

public class ProductViewPanel extends JPanel {
    private JButton btnAddNew;
    private JTextField txtTen, txtGia, txtMota;

    private void addEvents() {
        btnAddNew.addActionListener(e -> {
            SanPham sp = new SanPham();
            sp.setTenSp(txtTen.getText().trim());
            sp.setTrangThai("Kinh doanh");
            sp.setMoTa(txtMota.getText().trim());
            try {
                boolean success = SanPhamDAO.addSanPham(sp, Double.parseDouble(txtGia.getText()));
                if(success) {
                    JOptionPane.showMessageDialog(this, "Thêm sản phẩm thành công!");
                }
            } catch(Exception ex) { ex.printStackTrace(); }
        });
    }
}


// =========================================================================
// === 5.6.2. THUẬT TOÁN CẬP NHẬT ===

// 1. Kiểm tra ràng buộc trạng thái trước khi cập nhật
package Controller.Admin;

import ConnectDB.ConnectionUtils;
import java.sql.*;

public class HoaDonDAO {
    public static boolean saveStatus(int maHd) throws Exception {
        Connection con = ConnectionUtils.getMyConnection();
        String checkSql = "SELECT TRANG_THAI FROM HOA_DON WHERE MA_HD = ?";
        try (PreparedStatement psCheck = con.prepareStatement(checkSql)) {
            psCheck.setInt(1, maHd);
            try (ResultSet rs = psCheck.executeQuery()) {
                if (rs.next()) {
                    String oldStatus = rs.getString("TRANG_THAI");
                    if ("Đã hủy".equals(oldStatus)) {
                        throw new Exception("Không thể chỉnh sửa hóa đơn đã bị hủy!");
                    }
                }
            }
        }
        return true;
    }
}

// ===

// 2. Xác định điều kiện kích hoạt Stored Procedure thanh toán
boolean shouldCallSP = isEdit && "Chờ thanh toán".equals(oldStatus) && 
    ("Đã thanh toán".equalsIgnoreCase(trangThai) || "Hoàn thành".equalsIgnoreCase(trangThai));

// ===

// 3. Cập nhật thông tin cơ bản hóa đơn qua PreparedStatement
String sql = "UPDATE HOA_DON SET MA_KH=?, MA_NV=?, MA_CN=?, MA_KM=?, TONG_TIEN=?, GIAM_GIA=?, THANH_TIEN=?, PHUONG_THUC_TT=?, TRANG_THAI=? WHERE MA_HD=?";

// ===

// 4. Gọi Oracle Stored Procedure bằng JDBC CallableStatement
if (rows > 0 && shouldCallSP) {
    String spSql = "{call SP_THANH_TOAN_HOA_DON(?, ?)}";
    try (CallableStatement cs = con.prepareCall(spSql)) {
        cs.setInt(1, maHd);
        cs.setString(2, phuongThuc);
        cs.execute();
    }
}

// ===

// 5. Xử lý hoàn lại mã khuyến mãi trong trường hợp hủy hóa đơn
if (maKh != null && maKm != null) {
    String refundSql = "UPDATE VI_KHUYENMAI SET SO_LUONG = SO_LUONG + 1 WHERE MA_KH = ? AND MA_KM = ?";
    try (PreparedStatement psRefund = con.prepareStatement(refundSql)) {
        psRefund.setInt(1, maKh);
        psRefund.setInt(2, maKm);
        psRefund.executeUpdate();
    }
}


// =========================================================================
// === 5.6.3. THUẬT TOÁN XÓA ===

// 1. Nhận yêu cầu xóa hàng loạt từ giao diện người dùng
package View.Admin.Bill;

import Controller.Admin.HoaDonDAO;
import javax.swing.*;
import java.util.ArrayList;
import java.util.List;

public class BillPanel extends JPanel {
    private void deleteSelectedBills() {
        List<Integer> selectedIds = new ArrayList<>();
        // logic lấy danh sách các mã hóa đơn được chọn từ JTable...
        try {
            boolean success = HoaDonDAO.deleteHoaDons(selectedIds);
            if(success) JOptionPane.showMessageDialog(this, "Xóa mềm hóa đơn thành công!");
        } catch(Exception e) { e.printStackTrace(); }
    }
}

// ===

// 2. Thiết lập môi trường Transaction hàng loạt
Connection con = ConnectionUtils.getMyConnection();
con.setAutoCommit(false);

// ===

// 3. Thực hiện câu lệnh cập nhật trường đánh dấu xóa ẩn
String sqlHd = "UPDATE HOA_DON SET IS_DELETED = 1 WHERE MA_HD = ?";
try (PreparedStatement psHd = con.prepareStatement(sqlHd)) {
    for (int maHd : ids) {
        psHd.setInt(1, maHd);
        psHd.executeUpdate();
    }
}

// ===

// 4. Commit Transaction xóa mềm và phản hồi UI
con.commit();

// ===

// 5. Thuật toán phục hồi hóa đơn (Restore Algorithm)
public static boolean restoreHoaDon(int maHd) throws Exception {
    String sql = "UPDATE HOA_DON SET IS_DELETED = 0 WHERE MA_HD = ?";
    try (Connection con = ConnectionUtils.getMyConnection();
         PreparedStatement ps = con.prepareStatement(sql)) {
        ps.setInt(1, maHd);
        return ps.executeUpdate() > 0;
    }
}


// =========================================================================
// === 5.6.4. THUẬT TOÁN TÌM KIẾM ===

// 1. Khởi tạo cấu trúc SQL cơ bản
package Controller;

import ConnectDB.ConnectionUtils;
import Model.SanPham;
import java.sql.*;
import java.util.*;

public class SanPhamDAO {
    public static List<SanPham> searchAdvanced(List<Integer> catIds, Double minPrice, Double maxPrice) {
        StringBuilder sql = new StringBuilder("SELECT * FROM (SELECT SP.*, (SELECT NVL(MIN(GIA_BAN), 0) FROM BIEN_THE_SAN_PHAM BT WHERE BT.MA_SP = SP.MA_SP AND BT.TRANG_THAI != 'Ngừng kinh doanh') AS GIA_BAN FROM SAN_PHAM SP) WHERE 1=1 ");
        // Tiếp tục chèn các điều kiện lọc động...
    }
}

// ===

// 2. Ghép nối động tiêu chí bộ lọc giá bán
if (minPrice != null) {
    sql.append(" AND GIA_BAN >= ").append(minPrice);
}
if (maxPrice != null) {
    sql.append(" AND GIA_BAN <= ").append(maxPrice);
}

// ===

// 3. Ghép nối động danh sách danh mục sản phẩm (Mã LSP)
if (catIds != null && !catIds.isEmpty()) {
    sql.append(" AND MA_LSP IN (");
    for (int i = 0; i < catIds.size(); i++) {
        sql.append(catIds.get(i));
        if (i < catIds.size() - 1) sql.append(",");
    }
    sql.append(")");
}

// ===

// 4. Ghép nối từ khóa tìm kiếm theo tên không phân biệt hoa thường
sql.append(" AND LOWER(TEN_SP) LIKE LOWER('%").append(keyword).append("%')");

// ===

// 5. Thực thi truy vấn JDBC và ánh xạ kết quả về thực thể Java
List<SanPham> list = new ArrayList<>();
try (Connection con = ConnectionUtils.getMyConnection();
     PreparedStatement ps = con.prepareStatement(sql.toString());
     ResultSet rs = ps.executeQuery()) {
    while (rs.next()) {
        list.add(mapResultSetToSanPham(rs));
    }
} catch(Exception e) { e.printStackTrace(); }


// =========================================================================
// === 5.6.5. THUẬT TOÁN GỌI QUY TRÌNH NGHIỆP VỤ ĐẶC BIỆT ===

// 1. Chuẩn bị cú pháp gọi stored procedure với các tham số tương ứng
package Controller.Admin.ChamCong;

import ConnectDB.ConnectionUtils;
import java.sql.*;

public class ChamCongDAO {
    public static void tinhLuong(int maNv, int thang, int nam) {
        String sql = "{call SP_TINH_LUONG_NHAN_VIEN(?, ?, ?, ?, ?, ?, ?, ?, ?, ?)}";
        // Khởi tạo CallableStatement...
    }
}

// ===

// 2. Khởi tạo CallableStatement và truyền các tham số đầu vào (IN)
CallableStatement cs = con.prepareCall(sql);
cs.setInt(1, maNv);
cs.setInt(2, thang);
cs.setInt(3, nam);

// ===

// 3. Đăng ký kiểu dữ liệu cho các tham số kết quả trả về (OUT)
cs.registerOutParameter(4, Types.DOUBLE);  // Lương cơ bản
cs.registerOutParameter(5, Types.DOUBLE);  // Hệ số
cs.registerOutParameter(6, Types.INTEGER); // Số ca đã làm
cs.registerOutParameter(7, Types.INTEGER); // Số lần đi trễ
cs.registerOutParameter(8, Types.DOUBLE);  // Tiền thưởng chuyên cần
cs.registerOutParameter(9, Types.DOUBLE);  // Tiền phạt đi trễ
cs.registerOutParameter(10, Types.DOUBLE); // Tổng tiền thực nhận

// ===

// 4. Thực thi procedure trực tiếp trên CSDL Oracle
cs.execute();

// ===

// 5. Nhận kết quả đầu ra hiển thị trực tiếp lên Swing UI
double luongThucNhan = cs.getDouble(10);
System.out.println("Lương thực nhận: " + luongThucNhan);


// =========================================================================
// === 5.6.6. THUẬT TOÁN BÁO BIỂU XUẤT FILE BÁO CÁO ===

// 1. Hiển thị hộp thoại chọn thư mục lưu trữ file (JFileChooser)
package View.Admin;

import javax.swing.*;
import java.io.*;

public class UIUtils {
    public static void exportCSV(JTable table) {
        JFileChooser fileChooser = new JFileChooser();
        fileChooser.setDialogTitle("Chọn nơi lưu báo cáo");
        int userSelection = fileChooser.showSaveDialog(null);
        // Tiến hành xuất...
    }
}

// ===

// 2. Khởi tạo lớp ghi file với bộ đệm mã hóa UTF-8
File fileToSave = fileChooser.getSelectedFile();
BufferedWriter bw = new BufferedWriter(new OutputStreamWriter(
    new FileOutputStream(fileToSave), "UTF-8"));
bw.write("\uFEFF"); // Ghi BOM UTF-8

// ===

// 3. Duyệt tiêu đề cột của JTable ghi dòng đầu tiên của file
for (int i = 0; i < table.getColumnCount(); i++) {
    bw.write(table.getColumnName(i) + ",");
}
bw.newLine();

// ===

// 4. Duyệt lặp toàn bộ các dòng và ô dữ liệu của bảng Swing
for (int r = 0; r < table.getRowCount(); r++) {
    for (int c = 0; c < table.getColumnCount(); c++) {
        Object val = table.getValueAt(r, c);
        String cellStr = val != null ? val.toString().replace(",", ";") : "";
        bw.write(cellStr + ",");
    }
    bw.newLine();
}

// ===

// 5. Đóng bộ đệm ghi file và thông báo thành công cho người dùng
bw.close();
JOptionPane.showMessageDialog(null, "Xuất file báo cáo thành công!");


// =========================================================================
// === 5.6.7. THUẬT TOÁN GỬI EMAIL XÁC THỰC ===

// 1. Cấu hình tham số máy chủ SMTP của Google
package Common;

import java.util.Properties;
import javax.mail.*;

public class EmailService {
    public static boolean sendOTP(String toEmail, String otp) {
        Properties props = new Properties();
        props.put("mail.smtp.auth", "true");
        props.put("mail.smtp.starttls.enable", "true");
        props.put("mail.smtp.host", "smtp.gmail.com");
        props.put("mail.smtp.port", "587");
        // tiếp tục cấu hình...
    }
}

// ===

// 2. Khởi tạo phiên làm việc có xác thực người dùng
Session session = Session.getInstance(props,
    new javax.mail.Authenticator() {
        protected PasswordAuthentication getPasswordAuthentication() {
            return new PasswordAuthentication(SMTP_USER, SMTP_PASSWORD);
        }
    });

// ===

// 3. Tạo thông điệp và soạn thảo nội dung thư chứa OTP
Message message = new MimeMessage(session);
message.setFrom(new InternetAddress(SMTP_USER));
message.setRecipients(Message.RecipientType.TO, InternetAddress.parse(toEmail));
message.setSubject("Mã xác thực đăng ký tài khoản (OTP)");
String emailContent = "Mã OTP của bạn: " + otp;
message.setText(emailContent);

// ===

// 4. Thực hiện lệnh gửi thư qua mạng
Transport.send(message);
return true;

// ===

// 5. Thuật toán sinh mã OTP 6 chữ số ngẫu nhiên
public static String generateOTP() {
    java.util.Random random = new java.util.Random();
    int otp = 100000 + random.nextInt(900000);
    return String.valueOf(otp);
}


// =========================================================================
// === 5.6.8. THUẬT TOÁN THỐNG KÊ VÀ BIỂU ĐỒ HÓA ===

// 1. Truy vấn dữ liệu tổng hợp Doanh thu & Lợi nhuận từ DAO
package Controller.Admin;

import ConnectDB.ConnectionUtils;
import java.sql.*;
import java.util.*;

public class DashboardDAO {
    public static Map<String, double[]> getDoanhThuVaLoiNhuanTheoNgay(java.util.Date from, java.util.Date to) {
        Map<String, double[]> map = new LinkedHashMap<>();
        // SQL và logic kết nối...
        return map;
    }
}

// ===

// 2. Khởi tạo Dataset của thư viện JFreeChart
package View.Admin.DashBoard;

import org.jfree.data.category.DefaultCategoryDataset;
import java.util.Map;

public class DashboardChartFactory {
    public static DefaultCategoryDataset createDataset(Map<String, double[]> data) {
        DefaultCategoryDataset dataset = new DefaultCategoryDataset();
        for (Map.Entry<String, double[]> entry : data.entrySet()) {
            dataset.addValue(entry.getValue()[0], "Doanh thu", entry.getKey());
            dataset.addValue(entry.getValue()[1], "Lợi nhuận", entry.getKey());
        }
        return dataset;
    }
}

// ===

// 3. Thiết lập kiểu vẽ đường và định dạng hiển thị (màu sắc, độ dày nét vẽ)
LineAndShapeRenderer renderer = new LineAndShapeRenderer(true, true);
renderer.setSeriesPaint(0, java.awt.Color.BLUE);
renderer.setSeriesPaint(1, java.awt.Color.GREEN);
renderer.setSeriesStroke(0, new java.awt.BasicStroke(2.5f));

// ===

// 4. Định dạng hiển thị đơn vị tiền tệ trên trục tung Y
org.jfree.chart.axis.NumberAxis valueAxis = new org.jfree.chart.axis.NumberAxis("Số tiền (VND)");
valueAxis.setNumberFormatOverride(new java.text.DecimalFormat("#,##0"));

// ===

// 5. Đóng gói biểu đồ vào Swing Panel hiển thị lên màn hình
org.jfree.chart.plot.CategoryPlot plot = new org.jfree.chart.plot.CategoryPlot(dataset, categoryAxis, valueAxis, renderer);
org.jfree.chart.JFreeChart chart = new org.jfree.chart.JFreeChart("Thống kê doanh thu", plot);
org.jfree.chart.ChartPanel chartPanel = new org.jfree.chart.ChartPanel(chart);
