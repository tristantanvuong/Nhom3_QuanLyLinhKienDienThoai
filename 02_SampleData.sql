USE QL_LinhKien;
GO
SET NOCOUNT ON;
/* Chạy sau 01_CreateTables.sql và 03_StoredProcedures.sql. */
/* Mật khẩu demo: Demo@123 / Nhanvien@123 / Khoa@123 */

/* 1. Dọn dữ liệu cũ để chạy lại sạch trên DB test/demo */
DELETE FROM dbo.ChiTietPhieuKho;
DELETE FROM dbo.PhieuKho;
DELETE FROM dbo.LinhKien;
DELETE FROM dbo.NhaCungCap;
DELETE FROM dbo.NhomLinhKien;
DELETE FROM dbo.TaiKhoan;

DBCC CHECKIDENT ('dbo.TaiKhoan', RESEED, 0);
DBCC CHECKIDENT ('dbo.NhomLinhKien', RESEED, 0);
DBCC CHECKIDENT ('dbo.NhaCungCap', RESEED, 0);
DBCC CHECKIDENT ('dbo.LinhKien', RESEED, 0);
DBCC CHECKIDENT ('dbo.PhieuKho', RESEED, 0);

/* 2. Nạp danh mục gốc */
INSERT dbo.TaiKhoan(TenDangNhap, MatKhauHash, HoTen, VaiTro, TrangThai) VALUES
('chucuahang', CONVERT(char(64), HASHBYTES('SHA2_256', CONVERT(varbinary(max), N'Demo@123')), 2), N'Nguyễn Minh Anh', N'Chủ cửa hàng', 1),
('nhanvien01', CONVERT(char(64), HASHBYTES('SHA2_256', CONVERT(varbinary(max), N'Nhanvien@123')), 2), N'Trần Quốc Bảo', N'Nhân viên', 1),
('nhanvien02', CONVERT(char(64), HASHBYTES('SHA2_256', CONVERT(varbinary(max), N'Khoa@123')), 2), N'Lê Thu Hà', N'Nhân viên', 0);

INSERT dbo.NhomLinhKien(TenNhom, BienLoiNhuan) VALUES
(N'Màn hình', 30), (N'Pin', 40), (N'Cáp sạc', 60), (N'Phụ kiện', 50);

INSERT dbo.NhaCungCap(TenNCC, DienThoai, DiaChi) VALUES
(N'Công ty Linh kiện Minh Phát', '02435550101', N'Hà Nội'),
(N'Linh kiện Thành Công', '02435550102', N'Hà Nội'),
(N'Phụ tùng điện thoại An Khang', '02835550103', N'TP. Hồ Chí Minh'),
(N'Điện tử Hoàng Long', '02363550104', N'Đà Nẵng');

INSERT dbo.LinhKien(MaNhom, TenLK, DonViTinh, TonToiThieu, DangKinhDoanh)
SELECT n.MaNhom, v.TenLK, v.DVT, v.MinStock, v.Active
FROM (VALUES
    (N'Màn hình', N'Màn hình iPhone 11 OEM', N'Cái', 3, 1),
    (N'Màn hình', N'Màn hình iPhone 12 OLED', N'Cái', 2, 1),
    (N'Màn hình', N'Màn hình Samsung A52', N'Cái', 3, 1),
    (N'Màn hình', N'Màn hình iPhone X GX', N'Cái', 2, 1),
    (N'Màn hình', N'Màn hình Redmi Note 10', N'Cái', 2, 1),
    (N'Pin', N'Pin iPhone 11', N'Cái', 5, 1),
    (N'Pin', N'Pin iPhone 12', N'Cái', 4, 1),
    (N'Pin', N'Pin Samsung A52', N'Cái', 5, 1),
    (N'Pin', N'Pin Samsung A32', N'Cái', 4, 1),
    (N'Pin', N'Pin iPhone X', N'Cái', 3, 1),
    (N'Cáp sạc', N'Cáp sạc Type-C 1m', N'Sợi', 8, 1),
    (N'Cáp sạc', N'Cáp Lightning 1m', N'Sợi', 8, 1),
    (N'Cáp sạc', N'Cáp sạc Micro USB', N'Sợi', 6, 1),
    (N'Cáp sạc', N'Cáp sạc Type-C 2m', N'Sợi', 5, 1),
    (N'Cáp sạc', N'Cáp Lightning bọc dù', N'Sợi', 5, 1),
    (N'Phụ kiện', N'Củ sạc 20W', N'Cái', 5, 1),
    (N'Phụ kiện', N'Củ sạc Type-C 25W', N'Cái', 4, 1),
    (N'Phụ kiện', N'Tai nghe có dây', N'Cái', 4, 1),
    (N'Phụ kiện', N'Kính cường lực iPhone 11', N'Tấm', 10, 0),
    (N'Phụ kiện', N'Ốp lưng iPhone X', N'Cái', 5, 0)
) v(TenNhom, TenLK, DVT, MinStock, Active)
JOIN dbo.NhomLinhKien n ON n.TenNhom = v.TenNhom;
GO

/* 3. Tạo phiếu nhập mẫu */
DECLARE @Chu int = (SELECT MaTK FROM dbo.TaiKhoan WHERE TenDangNhap = 'chucuahang'),
        @NV  int = (SELECT MaTK FROM dbo.TaiKhoan WHERE TenDangNhap = 'nhanvien01'),
        @NCC int = (SELECT MIN(MaNCC) FROM dbo.NhaCungCap),
        @P int, @LK int, @So int,
        @Gia decimal(18,2), @LyDo nvarchar(20), @Ten nvarchar(100), @Qty int;

DECLARE @Nhap TABLE(N int IDENTITY(1,1), TenLK nvarchar(100), SL int, Gia decimal(18,2), XuLy nvarchar(20));
INSERT @Nhap(TenLK, SL, Gia, XuLy) VALUES
(N'Màn hình iPhone 11 OEM', 10, 850000, N'Duyệt'),
(N'Màn hình iPhone 11 OEM', 20, 900000, N'Duyệt'),
(N'Pin iPhone 11', 30, 250000, N'Duyệt'),
(N'Cáp sạc Type-C 1m', 40, 45000, N'Duyệt'),
(N'Củ sạc 20W', 25, 120000, N'Duyệt'),
(N'Màn hình iPhone 12 OLED', 8, 1450000, N'Chờ'),
(N'Pin iPhone 12', 12, 310000, N'Chờ'),
(N'Màn hình Samsung A52', 5, 980000, N'Từ chối'),
(N'Pin Samsung A52', 10, 280000, N'Hủy');

SET @So = 1;
WHILE @So <= 9
BEGIN
    SELECT @Ten = x.TenLK, @Gia = x.Gia, @Qty = x.SL, @LK = l.MaLK
    FROM @Nhap x
    JOIN dbo.LinhKien l ON l.TenLK = x.TenLK
    WHERE x.N = @So;

    EXEC dbo.usp_PhieuNhap_Them @NCC, @NV, @P OUTPUT;
    EXEC dbo.usp_ChiTietNhap_Them @P, @LK, @Qty, @Gia;

    SELECT @LyDo = x.XuLy FROM @Nhap x WHERE x.N = @So;
    IF @LyDo = N'Duyệt'   EXEC dbo.usp_PhieuNhap_Duyet @P, @Chu;
    IF @LyDo = N'Từ chối' EXEC dbo.usp_PhieuNhap_TuChoi @P, @Chu, N'Giá nhập cần xác nhận lại với nhà cung cấp.';
    IF @LyDo = N'Hủy'     EXEC dbo.usp_PhieuNhap_Huy @P, @NV, N'Nhân viên lập nhầm số lượng.';

    SET @So += 1;
END;

/* 4. Tạo phiếu xuất mẫu */
DECLARE @Xuat TABLE(N int IDENTITY(1,1), TenLK nvarchar(100), LyDo nvarchar(20), SL int);
INSERT @Xuat(TenLK, LyDo, SL) VALUES
(N'Màn hình iPhone 11 OEM', N'Bán lẻ', 2),
(N'Màn hình iPhone 11 OEM', N'Dùng sửa chữa', 1),
(N'Pin iPhone 11', N'Bán lẻ', 3),
(N'Pin iPhone 11', N'Dùng sửa chữa', 2),
(N'Cáp sạc Type-C 1m', N'Bán lẻ', 5),
(N'Cáp sạc Type-C 1m', N'Dùng sửa chữa', 2),
(N'Củ sạc 20W', N'Bán lẻ', 2),
(N'Củ sạc 20W', N'Dùng sửa chữa', 1),
(N'Màn hình iPhone 11 OEM', N'Bán lẻ', 1),
(N'Pin iPhone 11', N'Bán lẻ', 1),
(N'Cáp sạc Type-C 1m', N'Dùng sửa chữa', 1),
(N'Củ sạc 20W', N'Bán lẻ', 1);

SET @So = 1;
WHILE @So <= 12
BEGIN
    SELECT @Ten = x.TenLK,
           @LyDo = x.LyDo,
           @Qty = x.SL,
           @LK = l.MaLK,
           @Gia = CASE WHEN x.LyDo = N'Bán lẻ' THEN l.GiaBanDeXuat ELSE l.GiaVonBQ END
    FROM @Xuat x
    JOIN dbo.LinhKien l ON l.TenLK = x.TenLK
    WHERE x.N = @So;

    EXEC dbo.usp_PhieuXuat_Them @LyDo, @NV, @P OUTPUT;
    EXEC dbo.usp_ChiTietXuat_Them @P, @LK, @Qty, @Gia;

    SET @So += 1;
END;
GO

SELECT LoaiPhieu, TrangThai, COUNT(*) AS SoPhieu
FROM dbo.PhieuKho
GROUP BY LoaiPhieu, TrangThai
ORDER BY LoaiPhieu, TrangThai;

SELECT MaLK, TenLK, SoLuongTon, GiaVonBQ, GiaBanDeXuat, DangKinhDoanh
FROM dbo.LinhKien
ORDER BY MaLK;
GO
