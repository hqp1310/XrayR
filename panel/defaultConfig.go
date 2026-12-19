package panel

import "github.com/XrayR-project/XrayR/service/controller"

func getDefaultLogConfig() *LogConfig {
	return &LogConfig{
		Level:      "none",
		AccessPath: "",
		ErrorPath:  "",
	}
}

func getDefaultConnectionConfig() *ConnectionConfig {
	return &ConnectionConfig{
		Handshake:    4,
		ConnIdle:     120,
		UplinkOnly:   2,
		DownlinkOnly: 4,
		BufferSize:   32,
	}
}

func getDefaultControllerConfig() *controller.Config {
	return &controller.Config{
		ListenIP:               "0.0.0.0",
		SendIP:                 "0.0.0.0",
		UpdatePeriodic:         60,
		DNSType:                "AsIs",
		WSHeartbeatPeriod:      20,
		TrustedXForwardedFor:   []string{"CF-Connecting-IP", "X-Amz-Cf-Id", "True-Client-IP", "X-Real-IP"},
		DeviceOnlineMinTraffic: 200,
	}
}
