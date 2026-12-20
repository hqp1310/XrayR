package mydispatcher

import (
	"github.com/XrayR-project/XrayR/common/limiter"
	"github.com/xtls/xray-core/common"
	"github.com/xtls/xray-core/common/buf"
	"github.com/xtls/xray-core/features/stats"
)

type SizeStatWriter struct {
	Counter stats.Counter
	Writer  buf.Writer
}

func (w *SizeStatWriter) WriteMultiBuffer(mb buf.MultiBuffer) error {
	w.Counter.Add(int64(mb.Len()))
	return w.Writer.WriteMultiBuffer(mb)
}

func (w *SizeStatWriter) Close() error {
	return common.Close(w.Writer)
}

func (w *SizeStatWriter) Interrupt() {
	common.Interrupt(w.Writer)
}

type IPTrafficWriter struct {
	Limiter     *limiter.Limiter
	InboundInfo *limiter.InboundInfo
	Email       string
	IP          string
	Writer      buf.Writer
}

func (w *IPTrafficWriter) WriteMultiBuffer(mb buf.MultiBuffer) error {
	if n := uint64(mb.Len()); n > 0 {
		w.Limiter.AddIPTraffic(w.InboundInfo, w.Email, w.IP, n)
	}
	return w.Writer.WriteMultiBuffer(mb)
}

func (w *IPTrafficWriter) Close() error {
	return common.Close(w.Writer)
}

func (w *IPTrafficWriter) Interrupt() {
	common.Interrupt(w.Writer)
}

type IPTrafficReader struct {
	Limiter     *limiter.Limiter
	InboundInfo *limiter.InboundInfo
	Email       string
	IP          string
	Reader      buf.Reader
}

func (r *IPTrafficReader) ReadMultiBuffer() (buf.MultiBuffer, error) {
	mb, err := r.Reader.ReadMultiBuffer()
	if n := uint64(mb.Len()); n > 0 {
		r.Limiter.AddIPTraffic(r.InboundInfo, r.Email, r.IP, n)
	}
	return mb, err
}

func (r *IPTrafficReader) Close() error {
	return common.Close(r.Reader)
}

func (r *IPTrafficReader) Interrupt() {
	common.Interrupt(r.Reader)
}
