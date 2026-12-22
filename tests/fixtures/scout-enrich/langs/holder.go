package app

type Holder struct{ N int }

func (h Holder) target(x int) int {
	return x
}
