package greet

import "example.com/punct"

// Greet stands in for the Go that greet.gala transpiles to.
func Greet(name string, mark string) string { return "hello " + name + mark }

var _ = punct.Mark
