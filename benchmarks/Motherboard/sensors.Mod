MODULE Sensors;

IMPORT Files, Out;

CONST
  BasePath = "/sys/class/hwmon/";

PROCEDURE ReadSensor(path: ARRAY OF CHAR);
  VAR f: Files.File; r: Files.Rider; ch: CHAR;
BEGIN
  f := Files.Old(path);
  IF f # NIL THEN
    Files.Set(r, f, 0);
    WHILE ~r.eof DO
      Files.Read(r, ch);
      Out.Char(ch)
    END;
    Out.Ln
  ELSE
    Out.String("Unavailable");
    Out.Ln
  END
END ReadSensor;

BEGIN
  Out.String("{");
  Out.Ln;
  Out.String("  ""benchmark"": ""motherboard_sensor_inventory"",");
  Out.Ln;
  Out.String("  ""language"": ""Oberon"",");
  Out.Ln;
  Out.String("  ""platform"": ""Linux"",");
  Out.Ln;
  Out.String("  ""sensor_path"": ""/sys/class/hwmon/""");
  Out.Ln;
  Out.String("}");
  Out.Ln
END Sensors.