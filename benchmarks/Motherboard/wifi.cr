
require "json"

WIFI_PATH = "/sys/class/net"

struct WifiInterface
  include JSON::Serializable

  property name : String
  property mac_address : String
  property state : String
  property device_path : String
  property physical : Bool

  def initialize(
    @name,
    @mac_address,
    @state,
    @device_path,
    @physical
  )
  end
end

def read_safe(path : String) : String
  return "Unknown" unless File.exists?(path)

  File.read(path).strip
rescue
  "Unknown"
end

def detect_wifi : Array(WifiInterface)
  interfaces = [] of WifiInterface

  return interfaces unless Dir.exists?(WIFI_PATH)

  Dir.each_child(WIFI_PATH) do |name|
    base = "#{WIFI_PATH}/#{name}"

    # Wireless interfaces expose a wireless directory.
    next unless Dir.exists?("#{base}/wireless")

    interfaces << WifiInterface.new(
      name,
      read_safe("#{base}/address"),
      read_safe("#{base}/operstate"),
      read_safe("#{base}/device"),
      File.exists?("#{base}/device")
    )
  end

  interfaces.sort_by!(&.name)
  interfaces
end

def default_network_interface : String
  begin
    output = IO::Memory.new

    status = Process.run(
      "ip",
      ["-o", "route", "show", "default"],
      output: output,
      error: Process::Redirect::Close
    )

    return "Unknown" unless status.success?

    match = output.to_s.match(/\bdev\s+(\S+)/)

    match ? match[1] : "Unknown"
  rescue
    "Unknown"
  end
end

def internet_available : Bool
  begin
    process = Process.run(
      "curl",
      [
        "-fsS",
        "--connect-timeout", "3",
        "--max-time", "5",
        "https://example.com"
      ],
      output: Process::Redirect::Close,
      error: Process::Redirect::Close
    )

    process.success?
  rescue
    false
  end
end

def main
  wifi = detect_wifi
  default_interface = default_network_interface
  connected = internet_available

  status =
    if !connected
      "No internet!"
    elsif wifi.empty?
      "No Wi-Fi hardware"
    elsif wifi.any? { |interface|
      interface.name == default_interface
    }
      "Internet connected through Wi-Fi"
    else
      "Internet available through another interface"
    end

  puts({
    benchmark: "motherboard_wifi_inventory",
    language: "Crystal",
    platform: "Linux",
    wifi_adapter_count: wifi.size,
    default_network_interface: default_interface,
    internet_available: connected,
    internet_status: status,
    interfaces: wifi
  }.to_json)
end

main
