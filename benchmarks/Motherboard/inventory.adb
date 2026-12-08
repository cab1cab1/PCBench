
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Directories;
with GNATCOLL.JSON; use GNATCOLL.JSON;

procedure Inventory is

   function Read_Safe (Path : String) return String is
      File : File_Type;
   begin
      Open (File, In_File, Path);

      declare
         Result : constant String := Get_Line (File);
      begin
         Close (File);

         if Result'Length = 0 then
            return "Unknown";
         end if;

         return Result;
      end;

   exception
      when others =>
         if Is_Open (File) then
            Close (File);
         end if;
         return "Unknown";
   end Read_Safe;

   Report : JSON_Value := Create_Object;

   DMI_Path : constant String := "/sys/class/dmi/id/";

   Manufacturer : constant String :=
     Read_Safe (DMI_Path & "board_vendor");

   Model : constant String :=
     Read_Safe (DMI_Path & "board_name");

   Version : constant String :=
     Read_Safe (DMI_Path & "board_version");

   BIOS_Vendor : constant String :=
     Read_Safe (DMI_Path & "bios_vendor");

   BIOS_Version : constant String :=
     Read_Safe (DMI_Path & "bios_version");

   BIOS_Date : constant String :=
     Read_Safe (DMI_Path & "bios_date");

   Board_Serial : constant String :=
     Read_Safe (DMI_Path & "board_serial");

   Board_Asset_Tag : constant String :=
     Read_Safe (DMI_Path & "board_asset_tag");

   DMI_Available : constant Boolean :=
     Ada.Directories.Exists (DMI_Path & "board_name");

   PCI_Available : constant Boolean :=
     Ada.Directories.Exists ("/sys/bus/pci/devices");

begin

   Report.Set_Field (
      "benchmark",
      "motherboard_inventory");

   Report.Set_Field (
      "language",
      "Ada");

   Report.Set_Field (
      "platform",
      "Linux");

   Report.Set_Field (
      "dmi_available",
      DMI_Available);

   Report.Set_Field (
      "manufacturer",
      Manufacturer);

   Report.Set_Field (
      "model",
      Model);

   Report.Set_Field (
      "version",
      Version);

   Report.Set_Field (
      "serial",
      Board_Serial);

   Report.Set_Field (
      "asset_tag",
      Board_Asset_Tag);

   Report.Set_Field (
      "bios_vendor",
      BIOS_Vendor);

   Report.Set_Field (
      "bios_version",
      BIOS_Version);

   Report.Set_Field (
      "bios_date",
      BIOS_Date);

   Report.Set_Field (
      "pci_devices_available",
      PCI_Available);

   Put_Line (Report.Write);

end Inventory;
