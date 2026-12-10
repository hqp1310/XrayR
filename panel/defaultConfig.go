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
		UplinkOnly:   1,
		DownlinkOnly: 1,
		BufferSize:   16,
	}
}

func getDefaultControllerConfig() *controller.Config {
	return &controller.Config{
		ListenIP:             "0.0.0.0",
		SendIP:               "0.0.0.0",
		UpdatePeriodic:       60,
		DNSType:              "AsIs",
		WSHeartbeatPeriod:    30,
		TrustedXForwardedFor: []string{"CF-Connecting-IP", "X-Amz-Cf-Id"},
	}
}
