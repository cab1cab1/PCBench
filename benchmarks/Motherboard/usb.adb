
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Directories;
with GNATCOLL.JSON; use GNATCOLL.JSON;

procedure USB is

   USB_Path : constant String := "/sys/bus/usb/devices/";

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

   Devices : JSON_Array := Empty_Array;
   Report : JSON_Value := Create_Object;

   Search : Ada.Directories.Search_Type;
   Entry : Ada.Directories.Directory_Entry_Type;

   Count : Natural := 0;

begin

   if not Ada.Directories.Exists (USB_Path) then
      Report.Set_Field (
         "benchmark",
         "motherboard_usb_inventory");

      Report.Set_Field ("language", "Ada");
      Report.Set_Field ("platform", "Linux");
      Report.Set_Field ("available", False);
      Report.Set_Field (
         "error",
         "USB sysfs directory unavailable");

      Report.Set_Field ("device_count", 0);
      Report.Set_Field ("devices", Devices);

      Put_Line (Report.Write);
      return;
   end if;

   Ada.Directories.Start_Search (
      Search,
      Directory => USB_Path,
      Pattern => "*",
      Filter => (Ada.Directories.Directory => True, others => False));

   while Ada.Directories.More_Entries (Search) loop

      Ada.Directories.Get_Next_Entry (Search, Entry);

      declare
         Name : constant String :=
           Ada.Directories.Simple_Name (Entry);

         Base : constant String :=
           USB_Path & Name & "/";

         Vendor : constant String :=
           Read_Safe (Base & "idVendor");

         Product_ID : constant String :=
           Read_Safe (Base & "idProduct");

      begin

         if Vendor /= "Unknown"
           and then Product_ID /= "Unknown"
         then

            declare
               Device : JSON_Value := Create_Object;
            begin

               Device.Set_Field ("address", Name);
               Device.Set_Field ("vendor_id", Vendor);
               Device.Set_Field ("product_id", Product_ID);

               Device.Set_Field (
                  "manufacturer",
                  Read_Safe (Base & "manufacturer"));

               Device.Set_Field (
                  "product",
                  Read_Safe (Base & "product"));

               Device.Set_Field (
                  "serial",
                  Read_Safe (Base & "serial"));

               Device.Set_Field (
                  "speed_mbps",
                  Read_Safe (Base & "speed"));

               Append (Devices, Device);
               Count := Count + 1;

            end;
         end if;
      end;
   end loop;

   Ada.Directories.End_Search (Search);

   Report.Set_Field (
      "benchmark",
      "motherboard_usb_inventory");

   Report.Set_Field ("language", "Ada");
   Report.Set_Field ("platform", "Linux");
   Report.Set_Field ("available", True);
   Report.Set_Field ("device_count", Integer (Count));
   Report.Set_Field ("devices", Devices);

   Put_Line (Report.Write);

end USB;
