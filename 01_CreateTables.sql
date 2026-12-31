/* CSDL quản lý linh kiện điện thoại - SQL Server */
USE master;
GO
IF DB_ID(N'QL_LinhKien') IS NULL
    CREATE DATABASE QL_LinhKien;
GO
USE QL_LinhKien;
GO
 
IF OBJECT_ID(N'dbo.TaiKhoan', N'U') IS NULL
CREATE TABLE dbo.TaiKhoan(
    MaTK int IDENTITY(1,1) NOT NULL CONSTRAINT PK_TaiKhoan PRIMARY KEY,
    TenDangNhap varchar(50) NOT NULL CONSTRAINT UQ_TaiKhoan_TenDangNhap UNIQUE,
    MatKhauHash char(64) NOT NULL,
    HoTen nvarchar(100) NOT NULL,
    VaiTro nvarchar(20) NOT NULL,
    TrangThai bit NOT NULL CONSTRAINT DF_TaiKhoan_TrangThai DEFAULT (1),
    CONSTRAINT CK_TaiKhoan_VaiTro CHECK (VaiTro IN (N'Nhân viên',N'Chủ cửa hàng'))
);
GO
IF OBJECT_ID(N'dbo.NhomLinhKien', N'U') IS NULL
CREATE TABLE dbo.NhomLinhKien(
    MaNhom int IDENTITY(1,1) NOT NULL CONSTRAINT PK_NhomLinhKien PRIMARY KEY,
    TenNhom nvarchar(50) NOT NULL CONSTRAINT UQ_NhomLinhKien_TenNhom UNIQUE,
    BienLoiNhuan decimal(5,2) NOT NULL,
    CONSTRAINT CK_NhomLinhKien_BienLoiNhuan CHECK (BienLoiNhuan BETWEEN 0 AND 100)
);
GO
IF OBJECT_ID(N'dbo.NhaCungCap', N'U') IS NULL
CREATE TABLE dbo.NhaCungCap(
    MaNCC int IDENTITY(1,1) NOT NULL CONSTRAINT PK_NhaCungCap PRIMARY KEY,
    TenNCC nvarchar(100) NOT NULL,
    DienThoai varchar(15) NULL,
    DiaChi nvarchar(200) NULL
);
GO
IF OBJECT_ID(N'dbo.LinhKien', N'U') IS NULL
CREATE TABLE dbo.LinhKien(
    MaLK int IDENTITY(1,1) NOT NULL CONSTRAINT PK_LinhKien PRIMARY KEY,
    MaNhom int NOT NULL,
    TenLK nvarchar(100) NOT NULL,
    DonViTinh nvarchar(20) NOT NULL,
    TonToiThieu int NOT NULL CONSTRAINT DF_LinhKien_TonToiThieu DEFAULT (0),
    SoLuongTon int NOT NULL CONSTRAINT DF_LinhKien_SoLuongTon DEFAULT (0),
    GiaVonBQ decimal(18,2) NOT NULL CONSTRAINT DF_LinhKien_GiaVonBQ DEFAULT (0),
    GiaBanDeXuat decimal(18,0) NOT NULL CONSTRAINT DF_LinhKien_GiaBanDeXuat DEFAULT (0),
    DangKinhDoanh bit NOT NULL CONSTRAINT DF_LinhKien_DangKinhDoanh DEFAULT (1),
    CONSTRAINT FK_LinhKien_NhomLinhKien FOREIGN KEY (MaNhom) REFERENCES dbo.NhomLinhKien(MaNhom),
    CONSTRAINT CK_LinhKien_Ton CHECK (TonToiThieu >= 0 AND SoLuongTon >= 0),
    CONSTRAINT CK_LinhKien_Gia CHECK (GiaVonBQ >= 0 AND GiaBanDeXuat >= 0)
);
GO
IF OBJECT_ID(N'dbo.PhieuKho', N'U') IS NULL
CREATE TABLE dbo.PhieuKho(
    MaPhieu int IDENTITY(1,1) NOT NULL CONSTRAINT PK_PhieuKho PRIMARY KEY,
    LoaiPhieu nvarchar(10) NOT NULL,
    LyDoXuat nvarchar(20) NULL,
    MaNCC int NULL,
    NgayLap datetime2(0) NOT NULL CONSTRAINT DF_PhieuKho_NgayLap DEFAULT (SYSDATETIME()),
    MaNguoiLap int NOT NULL,
    TrangThai nvarchar(20) NOT NULL,
    MaNguoiXuLy int NULL,
    NgayXuLy datetime2(0) NULL,
    LyDoXuLy nvarchar(300) NULL,
    CONSTRAINT FK_PhieuKho_NhaCungCap FOREIGN KEY (MaNCC) REFERENCES dbo.NhaCungCap(MaNCC),
    CONSTRAINT FK_PhieuKho_NguoiLap FOREIGN KEY (MaNguoiLap) REFERENCES dbo.TaiKhoan(MaTK),
    CONSTRAINT FK_PhieuKho_NguoiXuLy FOREIGN KEY (MaNguoiXuLy) REFERENCES dbo.TaiKhoan(MaTK),
    CONSTRAINT CK_PhieuKho_TrangThai CHECK (TrangThai IN (N'Chờ duyệt',N'Đã chốt',N'Bị từ chối',N'Đã hủy')),
    CONSTRAINT CK_PhieuKho_Loai CHECK (
        (LoaiPhieu=N'Nhập' AND MaNCC IS NOT NULL AND LyDoXuat IS NULL)
        OR (LoaiPhieu=N'Xuất' AND MaNCC IS NULL AND LyDoXuat IN (N'Bán lẻ',N'Dùng sửa chữa') AND TrangThai=N'Đã chốt')
    ),
    CONSTRAINT CK_PhieuKho_XuLy CHECK (
        (LoaiPhieu=N'Nhập' AND TrangThai=N'Chờ duyệt' AND MaNguoiXuLy IS NULL AND NgayXuLy IS NULL)
        OR (LoaiPhieu=N'Nhập' AND TrangThai=N'Đã chốt' AND MaNguoiXuLy IS NOT NULL AND NgayXuLy IS NOT NULL)
        OR (LoaiPhieu=N'Nhập' AND TrangThai IN (N'Bị từ chối',N'Đã hủy') AND MaNguoiXuLy IS NOT NULL AND NgayXuLy IS NOT NULL AND NULLIF(LTRIM(RTRIM(LyDoXuLy)),N'') IS NOT NULL)
        OR (LoaiPhieu=N'Xuất' AND MaNguoiXuLy IS NULL AND NgayXuLy IS NULL)
    )
);
GO
IF OBJECT_ID(N'dbo.ChiTietPhieuKho', N'U') IS NULL
CREATE TABLE dbo.ChiTietPhieuKho(
    MaPhieu int NOT NULL,
    MaLK int NOT NULL,
    SoLuong int NOT NULL,
    DonGia decimal(18,2) NOT NULL,
    GiaVon decimal(18,2) NULL,
    CONSTRAINT PK_ChiTietPhieuKho PRIMARY KEY (MaPhieu,MaLK),
    CONSTRAINT FK_ChiTietPhieuKho_PhieuKho FOREIGN KEY (MaPhieu) REFERENCES dbo.PhieuKho(MaPhieu),
    CONSTRAINT FK_ChiTietPhieuKho_LinhKien FOREIGN KEY (MaLK) REFERENCES dbo.LinhKien(MaLK),
    CONSTRAINT CK_ChiTietPhieuKho_SoLuong CHECK (SoLuong > 0),
    CONSTRAINT CK_ChiTietPhieuKho_DonGia CHECK (DonGia >= 0),
    CONSTRAINT CK_ChiTietPhieuKho_GiaVon CHECK (GiaVon IS NULL OR GiaVon >= 0)
);
GO
 
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.PhieuKho') AND name=N'IX_PhieuKho_NgayLap')
    CREATE INDEX IX_PhieuKho_NgayLap ON dbo.PhieuKho(NgayLap,LoaiPhieu,TrangThai);
GO
