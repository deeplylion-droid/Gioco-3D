class_name MollaMano
extends RefCounted
## Molla smorzata per vettori: resta indietro, supera e torna. Esatta a ogni passo di tempo (non esplode a 20 fps).

var x := Vector3.ZERO
var v := Vector3.ZERO
var hz := 3.0
var smorza := 0.7


func _init(frequenza := 3.0, smorzamento := 0.7) -> void:
	hz = frequenza
	smorza = smorzamento


func passo(meta: Vector3, dt: float) -> Vector3:
	var w := TAU * hz
	var z := clampf(smorza, 0.05, 0.999)
	var wd := w * sqrt(1.0 - z * z)
	var e := exp(-z * w * dt)
	var c := cos(wd * dt)
	var s := sin(wd * dt)
	var d := x - meta
	var b := (v + d * (z * w)) / wd
	x = meta + (d * c + b * s) * e
	v = ((b * wd - d * (z * w)) * c - (d * wd + b * (z * w)) * s) * e
	return x


func colpo(impulso: Vector3) -> void:
	v += impulso


func ferma(dove := Vector3.ZERO) -> void:
	x = dove
	v = Vector3.ZERO
