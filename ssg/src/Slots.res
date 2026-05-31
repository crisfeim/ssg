type kind =
| Header(string)
| Pagehead(string)
| Pagefoot(string)
| Footer(string)

type t = {
	header?: kind,
	pagehead?: kind,
	pagefoot?: kind,
	footer?: kind
}
