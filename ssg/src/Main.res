open JsxDom

module Input = {
    let init = (props) => {
        let selectedItem = VanJS.state("Empanadas")

        <div className="ios-list iphone margin-x-auto">
            <input
                type_="radio"
                id="none"
                hidden=true
            />
            <div className="detail">
            <span className="title">
                {() => selectedItem.val}
            </span>
            </div>
        </div>
    }
}
