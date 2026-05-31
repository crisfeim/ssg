let asyncForEach = async (array, closure) => {
  for i in 0 to array->Array.length - 1 {
  	switch array->Array.get(i) {
   	| None => ()
    | Some(element) => await closure(element)
   }
  }
}
