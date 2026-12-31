USE QL_LinhKien;
GO
 
CREATE OR ALTER PROCEDURE dbo.usp_TaiKhoan_DangNhap
    @TenDangNhap varchar(50), @MatKhauHash char(64)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT MaTK,HoTen,VaiTro FROM dbo.TaiKhoan
    WHERE TenDangNhap=@TenDangNhap AND MatKhauHash=@MatKhauHash AND TrangThai=1;
    IF @@ROWCOUNT=0 THROW 51001,N'Tài khoản hoặc mật khẩu không đúng, hoặc tài khoản đã khóa.',1;
END;
GO
 
CREATE OR ALTER PROCEDURE dbo.usp_PhieuNhap_Them
    @MaNCC int, @MaNguoiLap int, @MaPhieu int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS(SELECT 1 FROM dbo.TaiKhoan WHERE MaTK=@MaNguoiLap AND TrangThai=1)
        THROW 51002,N'Tài khoản lập phiếu không hợp lệ hoặc đã khóa.',1;
    INSERT dbo.PhieuKho(LoaiPhieu,MaNCC,MaNguoiLap,TrangThai)
    VALUES(N'Nhập',@MaNCC,@MaNguoiLap,N'Chờ duyệt');
    SET @MaPhieu=CONVERT(int,SCOPE_IDENTITY());
END;
GO
 
CREATE OR ALTER PROCEDURE dbo.usp_ChiTietNhap_Them
    @MaPhieu int,@MaLK int,@SoLuong int,@DonGia decimal(18,2)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS(SELECT 1 FROM dbo.PhieuKho WHERE MaPhieu=@MaPhieu AND LoaiPhieu=N'Nhập' AND TrangThai=N'Chờ duyệt')
        THROW 51003,N'Chỉ được thêm dòng vào phiếu nhập đang chờ duyệt.',1;
    IF NOT EXISTS(SELECT 1 FROM dbo.LinhKien WHERE MaLK=@MaLK AND DangKinhDoanh=1)
        THROW 51004,N'Linh kiện không tồn tại hoặc đã ngừng kinh doanh.',1;
    INSERT dbo.ChiTietPhieuKho(MaPhieu,MaLK,SoLuong,DonGia,GiaVon)
    VALUES(@MaPhieu,@MaLK,@SoLuong,@DonGia,NULL);
END;
GO
 
CREATE OR ALTER PROCEDURE dbo.usp_PhieuNhap_Duyet
    @MaPhieu int,@MaNguoiXuLy int
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF NOT EXISTS(SELECT 1 FROM dbo.TaiKhoan WHERE MaTK=@MaNguoiXuLy AND VaiTro=N'Chủ cửa hàng' AND TrangThai=1)
        THROW 51005,N'Chỉ chủ cửa hàng đang hoạt động được duyệt phiếu nhập.',1;
    BEGIN TRAN;
    IF NOT EXISTS(SELECT 1 FROM dbo.PhieuKho WITH(UPDLOCK,HOLDLOCK) WHERE MaPhieu=@MaPhieu AND LoaiPhieu=N'Nhập' AND TrangThai=N'Chờ duyệt')
        THROW 51006,N'Phiếu không tồn tại hoặc không còn ở trạng thái Chờ duyệt.',1;
    IF NOT EXISTS(SELECT 1 FROM dbo.ChiTietPhieuKho WHERE MaPhieu=@MaPhieu)
        THROW 51007,N'Phiếu nhập phải có ít nhất một dòng chi tiết.',1;
 
    ;WITH GiaMoi AS(
        SELECT l.MaLK,l.SoLuongTon,l.GiaVonBQ,l.GiaBanDeXuat,n.BienLoiNhuan,
               d.SoLuong,d.DonGia,
               CONVERT(decimal(18,2),CASE WHEN l.SoLuongTon=0 THEN d.DonGia
                 ELSE (l.SoLuongTon*l.GiaVonBQ+d.SoLuong*d.DonGia)/(l.SoLuongTon+d.SoLuong) END) AS VonMoi
        FROM dbo.ChiTietPhieuKho d
        JOIN dbo.LinhKien l WITH(UPDLOCK,HOLDLOCK) ON l.MaLK=d.MaLK
        JOIN dbo.NhomLinhKien n ON n.MaNhom=l.MaNhom
        WHERE d.MaPhieu=@MaPhieu
    )
    UPDATE l SET SoLuongTon=g.SoLuongTon+g.SoLuong,
        GiaVonBQ=g.VonMoi,
        GiaBanDeXuat=CONVERT(decimal(18,0),CEILING((g.VonMoi*(1+g.BienLoiNhuan/100.0))/1000.0)*1000)
    FROM dbo.LinhKien l JOIN GiaMoi g ON g.MaLK=l.MaLK;
 
    UPDATE dbo.PhieuKho SET TrangThai=N'Đã chốt',MaNguoiXuLy=@MaNguoiXuLy,NgayXuLy=SYSDATETIME()
    WHERE MaPhieu=@MaPhieu;
    COMMIT;
END;
GO
 
CREATE OR ALTER PROCEDURE dbo.usp_PhieuNhap_TuChoi
    @MaPhieu int,@MaNguoiXuLy int,@LyDo nvarchar(300)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS(SELECT 1 FROM dbo.TaiKhoan WHERE MaTK=@MaNguoiXuLy AND VaiTro=N'Chủ cửa hàng' AND TrangThai=1)
        THROW 51008,N'Chỉ chủ cửa hàng đang hoạt động được từ chối phiếu.',1;
    IF NULLIF(LTRIM(RTRIM(@LyDo)),N'') IS NULL THROW 51009,N'Phải nhập lý do từ chối.',1;
    UPDATE dbo.PhieuKho SET TrangThai=N'Bị từ chối',MaNguoiXuLy=@MaNguoiXuLy,NgayXuLy=SYSDATETIME(),LyDoXuLy=@LyDo
    WHERE MaPhieu=@MaPhieu AND LoaiPhieu=N'Nhập' AND TrangThai=N'Chờ duyệt';
    IF @@ROWCOUNT=0 THROW 51010,N'Phiếu không tồn tại hoặc không còn chờ duyệt.',1;
END;
GO
 
CREATE OR ALTER PROCEDURE dbo.usp_PhieuNhap_Huy
    @MaPhieu int,@MaNguoiXuLy int,@LyDo nvarchar(300)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS(SELECT 1 FROM dbo.TaiKhoan WHERE MaTK=@MaNguoiXuLy AND TrangThai=1)
        THROW 51011,N'Tài khoản xử lý không hợp lệ hoặc đã khóa.',1;
    IF NULLIF(LTRIM(RTRIM(@LyDo)),N'') IS NULL THROW 51012,N'Phải nhập lý do hủy.',1;
    UPDATE dbo.PhieuKho SET TrangThai=N'Đã hủy',MaNguoiXuLy=@MaNguoiXuLy,NgayXuLy=SYSDATETIME(),LyDoXuLy=@LyDo
    WHERE MaPhieu=@MaPhieu AND LoaiPhieu=N'Nhập' AND TrangThai=N'Chờ duyệt'
      AND (MaNguoiLap=@MaNguoiXuLy OR EXISTS(SELECT 1 FROM dbo.TaiKhoan WHERE MaTK=@MaNguoiXuLy AND VaiTro=N'Chủ cửa hàng'));
    IF @@ROWCOUNT=0 THROW 51013,N'Không có quyền hủy hoặc phiếu không còn chờ duyệt.',1;
END;
GO
 
CREATE OR ALTER PROCEDURE dbo.usp_PhieuXuat_Them
    @LyDoXuat nvarchar(20),@MaNguoiLap int,@MaPhieu int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS(SELECT 1 FROM dbo.TaiKhoan WHERE MaTK=@MaNguoiLap AND TrangThai=1)
        THROW 51014,N'Tài khoản lập phiếu không hợp lệ hoặc đã khóa.',1;
    INSERT dbo.PhieuKho(LoaiPhieu,LyDoXuat,MaNguoiLap,TrangThai)
    VALUES(N'Xuất',@LyDoXuat,@MaNguoiLap,N'Đã chốt');
    SET @MaPhieu=CONVERT(int,SCOPE_IDENTITY());
END;
GO
 
CREATE OR ALTER PROCEDURE dbo.usp_ChiTietXuat_Them
    @MaPhieu int,@MaLK int,@SoLuong int,@DonGia decimal(18,2)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @LyDo nvarchar(20),@GiaVon decimal(18,2),@Ton int;
    BEGIN TRAN;
    SELECT @LyDo=LyDoXuat FROM dbo.PhieuKho WITH(UPDLOCK,HOLDLOCK)
    WHERE MaPhieu=@MaPhieu AND LoaiPhieu=N'Xuất' AND TrangThai=N'Đã chốt';
    IF @LyDo IS NULL THROW 51015,N'Phiếu xuất không tồn tại hoặc không hợp lệ.',1;
    SELECT @Ton=SoLuongTon,@GiaVon=GiaVonBQ FROM dbo.LinhKien WITH(UPDLOCK,HOLDLOCK)
    WHERE MaLK=@MaLK AND DangKinhDoanh=1;
    IF @Ton IS NULL THROW 51016,N'Linh kiện không tồn tại hoặc đã ngừng kinh doanh.',1;
    IF @SoLuong<=0 THROW 51017,N'Số lượng phải lớn hơn 0.',1;
    IF @SoLuong>@Ton THROW 51018,N'Số lượng xuất vượt quá tồn kho.',1;
    IF @LyDo=N'Bán lẻ' AND @DonGia<@GiaVon THROW 51019,N'Giá bán lẻ không được thấp hơn giá vốn.',1;
    IF @LyDo=N'Dùng sửa chữa' AND @DonGia<>@GiaVon THROW 51020,N'Đơn giá dùng sửa chữa phải bằng giá vốn.',1;
    UPDATE dbo.LinhKien SET SoLuongTon=SoLuongTon-@SoLuong WHERE MaLK=@MaLK;
    INSERT dbo.ChiTietPhieuKho(MaPhieu,MaLK,SoLuong,DonGia,GiaVon)
    VALUES(@MaPhieu,@MaLK,@SoLuong,@DonGia,@GiaVon);
    COMMIT;
END;
GO
 
CREATE OR ALTER PROCEDURE dbo.usp_PhieuKho_LayChiTiet @MaPhieu int
AS
BEGIN
    SET NOCOUNT ON;
    SELECT p.MaPhieu,p.LoaiPhieu,p.LyDoXuat,p.NgayLap,p.TrangThai,p.LyDoXuLy,
           p.MaNguoiLap,p.MaNguoiXuLy,p.NgayXuLy,n.TenNCC,
           l.MaLK,l.TenLK,d.SoLuong,d.DonGia,d.GiaVon,
           CONVERT(decimal(18,2),d.SoLuong*d.DonGia) AS ThanhTien
    FROM dbo.PhieuKho p LEFT JOIN dbo.NhaCungCap n ON n.MaNCC=p.MaNCC
    LEFT JOIN dbo.ChiTietPhieuKho d ON d.MaPhieu=p.MaPhieu
    LEFT JOIN dbo.LinhKien l ON l.MaLK=d.MaLK
    WHERE p.MaPhieu=@MaPhieu;
END;
GO
