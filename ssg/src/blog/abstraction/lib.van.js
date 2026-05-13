export const List = ({ title, items, classes }) => {
  const { div, p, ul, input, label, span, li } = van.tags;
  const uid = 'u' + Math.random().toString(36).slice(2, 7);
  const parsedItems = items.split("|");
  const selectedItem = van.state(parsedItems[0]);

  return div({ class: `ios-list iphone reset margin-x-auto${classes ? ' ' + classes : ''}` },
    input({ type: "radio", name: uid, id: `${uid}-none`, class: "none-input", checked: true, hidden: true }),
    ...parsedItems.map((item, i) =>
      input({ type: "radio", name: uid, id: `${uid}-${i}`, hidden: true, onclick: () => selectedItem.val = item })
    ),
    div({ class: "list" },
      p({ class: "title" }, title),
      ul(
        ...parsedItems.map((item, i) =>
          label({ for: `${uid}-${i}` }, li(item))
        )
      )
    ),
    div({ class: "detail" },
      div({ class: "navbar" },
        label({ class: "navbutton", for: `${uid}-none` }, span({ class: "chevron" }), " Back"),
        span({ class: "title" }, () => selectedItem.val)
      ),
      div({ class: "content" }, () => selectedItem.val)
    )
  );
}

export const Tabbar = () => {
  const { svg, path } = van.tags("http://www.w3.org/2000/svg");
  const { div } = van.tags;
  const index = van.state(0);
  const tabs = [
    {
      title: "🔪 Favorite recipes",
      items: "🇨🇴 Empanadas|🇪🇸 Paella|🇫🇷 Kouign-amann",
      icon: "M8.55284 3.00012C7.93598 3.00012 7.23841 3.06514 6.57209 3.29224C2.55494 4.60387 1.26341 8.894 2.39877 12.43L2.40354 12.4448L2.40877 12.4595C3.03435 14.2174 4.04226 15.8127 5.35336 17.1249L5.36091 17.1324L5.36862 17.1398C7.23782 18.9323 9.27254 20.4953 11.4756 21.8515L11.9934 22.1703L12.5147 21.8573C14.7226 20.5315 16.7964 18.9254 18.6432 17.1474L18.649 17.1419L18.6547 17.1362C19.9771 15.8215 20.9851 14.2144 21.6015 12.4549L21.6066 12.4402L21.6113 12.4253C22.7251 8.89703 21.4401 4.60176 17.4507 3.30948C16.7976 3.09221 16.1236 3.00012 15.4648 3.00012C13.9828 3.00011 12.8858 3.62064 12.0004 4.25309C11.1219 3.62545 10.0176 3.00012 8.55284 3.00012Z"
    },
    {
      title: "🔪 Latest recipes",
      items: "🇪🇸 Gazpacho",
      icon: "M12 21C16.9706 21 21 16.9706 21 12C21 7.02944 16.9706 3 12 3C7.02944 3 3 7.02944 3 12C3 16.9706 7.02944 21 12 21ZM13 6.5C13 5.94772 12.5523 5.5 12 5.5C11.4477 5.5 11 5.94772 11 6.5V11.75C11 12.4404 11.5596 13 12.25 13H15.5C16.0523 13 16.5 12.5523 16.5 12C16.5 11.4477 16.0523 11 15.5 11H13V6.5Z"
    }
  ]
  
  return div({ class: "ios-list iphone reset margin-x-auto" },
    ...tabs.map((tab, i) =>
      div({ class: () => i === index.val ? "tab-content selected" : "tab-content" },
        List({ title: tab.title, items: tab.items })
      )
    ),
    div({ class: "tabbar" },
      ...tabs.map((tab, i) =>
        div({
          class: () => i === index.val ? "tab selected" : "tab",
          onclick:  () => index.val = i
        },
          div({ class: "icon" },
            svg({ viewBox: "0 0 24 24", xmlns: "http://www.w3.org/2000/svg" },
              path({ "fill-rule": "evenodd", "clip-rule": "evenodd", d: tab.icon })
            )
          )
        )
      )
    )
  );
}

Tabbar.dynamic = true
List.dynamic = true