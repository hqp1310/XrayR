package cmd

import (
	"fmt"

	"github.com/spf13/cobra"
	"github.com/xtls/xray-core/core"
)

var (
	version  = "0.9.8.1-VN"
	codename = "XrayR"
	intro    = "Backend Xray hiệu năng cao, tối ưu CDN 4G VN & RAM - Bản Việt Hóa bởi Phương Liên 4G"
)

func init() {
	rootCmd.AddCommand(&cobra.Command{
		Use:   "version",
		Short: "Xem thông tin phiên bản XrayR",
		Run: func(cmd *cobra.Command, args []string) {
			showVersion()
		},
	})
}

func showVersion() {
	fmt.Printf("%s %s (Xray-core v%s | %s) \n", codename, version, core.Version(), intro)
}
