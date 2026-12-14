import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Basic // Убирает артефакты при наведении на кнопки
import QtQuick.Layouts
import QtCharts

ApplicationWindow {
    id: root
    width: 1100
    height: 750
    visible: true
    title: qsTr("Личные финансы")
    color: "#F5F7FA"

    RowLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 20

        // ЛЕВАЯ КОЛОНКА
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 20

            // Карточки
            RowLayout {
                Layout.fillWidth: true
                spacing: 16

                Rectangle {
                    Layout.fillWidth: true; implicitHeight: 110; radius: 12; color: "white"; border.color: "#E2E8F0"
                    ColumnLayout {
                        anchors.fill: parent; anchors.margins: 16
                        Label { text: "💳 Баланс"; color: "#64748B" }
                        Label {
                            text: backend.balance.toLocaleString(Qt.locale("ru_RU"), 'f', 0) + " ₽"
                            font.pixelSize: 24; font.bold: true; color: "#3B82F6"
                        }
                    }
                }
                Rectangle {
                    Layout.fillWidth: true; implicitHeight: 110; radius: 12; color: "white"; border.color: "#E2E8F0"
                    ColumnLayout {
                        anchors.fill: parent; anchors.margins: 16
                        Label { text: "📈 Доходы"; color: "#64748B" }
                        Label {
                            text: backend.totalIncome.toLocaleString(Qt.locale("ru_RU"), 'f', 0) + " ₽"
                            font.pixelSize: 24; font.bold: true; color: "#10B981"
                        }
                    }
                }
                Rectangle {
                    Layout.fillWidth: true; implicitHeight: 110; radius: 12; color: "white"; border.color: "#E2E8F0"
                    ColumnLayout {
                        anchors.fill: parent; anchors.margins: 16
                        Label { text: "📉 Расходы"; color: "#64748B" }
                        Label {
                            text: backend.totalExpense.toLocaleString(Qt.locale("ru_RU"), 'f', 0) + " ₽"
                            font.pixelSize: 24; font.bold: true; color: "#EF4444"
                        }
                    }
                }
            }

            // График
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 12
                color: "white"
                border.color: "#E2E8F0"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 8

                    Label {
                        text: "Расходы по категориям"
                        font.pixelSize: 15
                        font.bold: true
                        color: "#1E293B"
                    }

                    ChartView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        legend.alignment: Qt.AlignBottom
                        antialiasing: true
                        backgroundColor: "transparent"

                        PieSeries {
                            id: pieSeries
                            holeSize: 0.45

                            Component.onCompleted: updatePie()
                            Connections {
                                target: backend
                                function onTotalExpenseChanged() { pieSeries.updatePie() }
                            }

                            function updatePie() {
                                pieSeries.clear()
                                var data = backend.expensesByCategory
                                var colors = ["#F59E0B", "#3B82F6", "#8B5CF6", "#EC4899", "#94A3B8", "#10B981", "#EF4444"]
                                var i = 0
                                for (var category in data) {
                                    var slice = pieSeries.append(category, data[category])
                                    slice.color = colors[i % colors.length]
                                    
                                    // Включаем подпись
                                    slice.labelVisible = true
                                    slice.labelColor = "#1E293B"
                                    slice.labelFont.pixelSize = 12
                                    
                                    // Используем Qt.binding, чтобы процент обновился после добавления всех секторов
                                    slice.label = Qt.binding(function(s, cat) {
                                        return function() {
                                            return cat + " (" + (s.percentage * 100).toFixed(1) + "%)"
                                        }
                                    }(slice, category))
                                    
                                    i++
                                }
                            }
                        }
                    }
                }
            }
        }

        // ПРАВАЯ КОЛОНКА: СПИСОК С ФИЛЬТРАМИ
        Rectangle {
            Layout.preferredWidth: 420
            Layout.fillHeight: true
            radius: 12
            color: "white"
            border.color: "#E2E8F0"

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 12

                // Заголовок и счетчик
                RowLayout {
                    Layout.fillWidth: true
                    Label {
                        text: "Операции"
                        font.pixelSize: 16; font.bold: true; color: "#1E293B"
                        Layout.fillWidth: true
                    }
                    Label {
                        text: proxy.count() + " шт."
                        font.pixelSize: 12; color: "#64748B"
                    }
                }

                // Панель фильтров и поиска
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    TextField {
                        id: searchField
                        Layout.fillWidth: true
                        placeholderText: "🔍 Поиск по названию или категории..."
                        placeholderTextColor: "#94A3B8" // Серый цвет для подсказки
                        color: "#1E293B"               // Темный цвет для вводимого текста
                        selectionColor: "#3B82F6"      // Синий цвет выделения
                        selectedTextColor: "white"
                        
                        background: Rectangle {
                            implicitHeight: 36
                            color: "#F8FAFC"           // Светло-серый фон поля
                            border.color: searchField.activeFocus ? "#3B82F6" : "#CBD5E1" // Рамка синеет при клике
                            border.width: 1
                            radius: 6
                        }
                        
                        leftPadding: 10
                        rightPadding: 10
                        font.pixelSize: 14
                        
                        onTextChanged: proxy.setSearchText(text)
                    }                  

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        // Вкладки-переключатели
                        Button {
                            text: "Все"
                            Layout.fillWidth: true
                            padding: 6
                            background: Rectangle {
                                color: proxy.current_filter === "all" ? "#E2E8F0" : "transparent"
                                border.color: "#CBD5E1"
                                radius: 6
                            }
                            contentItem: Text {
                                text: parent.text
                                color: proxy.current_filter === "all" ? "#0F172A" : "#64748B"
                                font.pixelSize: 13; font.bold: true
                                horizontalAlignment: Text.AlignHCenter
                            }
                            onClicked: { proxy.setFilter("all"); proxy.current_filter = "all" }
                        }
                        Button {
                            text: "Доходы"
                            Layout.fillWidth: true
                            padding: 6
                            background: Rectangle {
                                color: proxy.current_filter === "income" ? "#D1FAE5" : "transparent"
                                border.color: "#CBD5E1"
                                radius: 6
                            }
                            contentItem: Text {
                                text: parent.text
                                color: proxy.current_filter === "income" ? "#065F46" : "#64748B"
                                font.pixelSize: 13; font.bold: true
                                horizontalAlignment: Text.AlignHCenter
                            }
                            onClicked: { proxy.setFilter("income"); proxy.current_filter = "income" }
                        }
                        Button {
                            text: "Расходы"
                            Layout.fillWidth: true
                            padding: 6
                            background: Rectangle {
                                color: proxy.current_filter === "expense" ? "#FEE2E2" : "transparent"
                                border.color: "#CBD5E1"
                                radius: 6
                            }
                            contentItem: Text {
                                text: parent.text
                                color: proxy.current_filter === "expense" ? "#991B1B" : "#64748B"
                                font.pixelSize: 13; font.bold: true
                                horizontalAlignment: Text.AlignHCenter
                            }
                            onClicked: { proxy.setFilter("expense"); proxy.current_filter = "expense" }
                        }
                    }
                }

                Rectangle { Layout.fillWidth: true; height: 1; color: "#E2E8F0" }

                // Список
                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 6
                    model: backend.transactions // Использует прокси-модель

                    delegate: TransactionItem {
                        width: ListView.view.width
                        title: model.title
                        category: model.category
                        amount: model.amount
                        date: model.date
                        isIncome: model.isIncome
                        icon: model.icon
                    }

                    ScrollBar.vertical: ScrollBar {}
                }

                Button {
                    text: "+ Добавить операцию"
                    font.pixelSize: 14
                    padding: 10
                    anchors.left: parent.left
                    anchors.right: parent.right
                    background: Rectangle {
                        color: parent.hovered ? "#1D4ED8" : "#2563EB"
                        radius: 8
                    }
                    contentItem: Text {
                        text: parent.text
                        color: "white"
                        font: parent.font
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                    onClicked: addDialog.open()
                }
            }
        }
    }

    // Диалог
    Dialog {
        id: addDialog
        title: "Новая операция"
        modal: true
        anchors.centerIn: parent
        width: 400
        padding: 20

        // Делаем фон диалогового окна белым
        background: Rectangle {
            color: "white"
            radius: 12
            border.color: "#E2E8F0"
        }

        // Делаем заголовок темным
        header: Label {
            text: addDialog.title
            font.pixelSize: 18
            font.bold: true
            color: "#1E293B"
            padding: 16
        }

        ColumnLayout {
            width: parent.width
            spacing: 16

            // Стилизованное поле "Название"
            TextField { 
                id: titleField
                Layout.fillWidth: true
                placeholderText: "Название"
                placeholderTextColor: "#94A3B8"
                color: "#1E293B"
                background: Rectangle { color: "#F8FAFC"; border.color: "#CBD5E1"; radius: 6 }
            }

            // Стилизованный ComboBox
            ComboBox { 
                id: typeCombo
                Layout.fillWidth: true
                model: ["Расход", "Доход"]
                
                // Стилизуем сам ComboBox (как в прошлом шаге)
                contentItem: Text {
                    leftPadding: 10
                    text: typeCombo.displayText
                    font: typeCombo.font
                    color: "#1E293B"
                    verticalAlignment: Text.AlignVCenter
                }
                background: Rectangle { 
                    color: "#F8FAFC"
                    border.color: "#CBD5E1"
                    radius: 6 
                }
                
                // 1. Стилизуем выпадающее меню
                popup: Popup {
                    y: typeCombo.height + 4
                    width: typeCombo.width
                    implicitHeight: contentItem.implicitHeight + 8
                    padding: 4

                    contentItem: ListView {
                        clip: true
                        implicitHeight: contentHeight
                        model: typeCombo.popup.visible ? typeCombo.delegateModel : null
                        currentIndex: typeCombo.highlightedIndex
                        ScrollIndicator.vertical: ScrollIndicator { }
                    }

                    background: Rectangle {
                        color: "white"
                        border.color: "#E2E8F0"
                        radius: 8
                    }
                }
                
                // 2. Стилизуем сами элементы списка
                delegate: ItemDelegate {
                    width: typeCombo.width
                    height: 36
                    highlighted: typeCombo.highlightedIndex === index

                    contentItem: Text {
                        text: modelData
                        color: "#1E293B"
                        font: typeCombo.font
                        elide: Text.ElideRight
                        verticalAlignment: Text.AlignVCenter
                        leftPadding: 10
                    }

                    background: Rectangle {
                        // При наведении или выборе элемент будет подсвечиваться серым
                        color: parent.highlighted ? "#E2E8F0" : "transparent"
                        radius: 4
                    }
                }
            }

            // Стилизованное поле "Сумма"
            TextField { 
                id: amountField
                Layout.fillWidth: true
                placeholderText: "Сумма"
                placeholderTextColor: "#94A3B8"
                color: "#1E293B"
                validator: DoubleValidator { bottom: 0 }
                background: Rectangle { color: "#F8FAFC"; border.color: "#CBD5E1"; radius: 6 }
            }

            // Стилизованное поле "Категория"
            TextField { 
                id: categoryField
                Layout.fillWidth: true
                placeholderText: "Категория"
                placeholderTextColor: "#94A3B8"
                color: "#1E293B"
                background: Rectangle { color: "#F8FAFC"; border.color: "#CBD5E1"; radius: 6 }
            }
        }

        // Стилизация нижних кнопок (ОК / Отмена)
        standardButtons: Dialog.Ok | Dialog.Cancel
        footer: DialogButtonBox {
            background: Rectangle { color: "transparent" }
            delegate: Button {
                background: Rectangle {
                    color: parent.hovered ? "#E2E8F0" : "#F1F5F9"
                    radius: 6
                    border.color: "#CBD5E1"
                }
                contentItem: Text {
                    text: parent.text
                    color: "#1E293B"
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }

        onAccepted: {
            if (titleField.text && amountField.text) {
                backend.add(
                    titleField.text,
                    categoryField.text || "Прочее",
                    parseFloat(amountField.text) || 0,
                    typeCombo.currentIndex === 1
                )
                titleField.clear()
                amountField.clear()
                categoryField.clear()
            }
        }
    }
}