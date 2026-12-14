import sys
import json
import os
import random
from datetime import datetime, timedelta
from PyQt6.QtWidgets import QApplication
from PyQt6.QtQml import QQmlApplicationEngine
from PyQt6.QtCore import (
    QObject, pyqtSlot, pyqtProperty, QAbstractListModel, 
    Qt, QModelIndex, pyqtSignal, QSortFilterProxyModel, QVariant
)

# --- Генератор тестовых данных ---
def generate_test_data():
    if os.path.exists("data.json"):
        return
    
    categories = {
        "Еда": ["Пятёрочка", "Магнит", "ВкусВилл", "Шоколад", "Кофе"],
        "Транспорт": ["Метро", "Такси", "Бензин", "Автобус"],
        "Жильё": ["Аренда", "Коммуналка", "Интернет"],
        "Развлечения": ["Кино", "Steam", "Концерт", "Бар"],
        "Здоровье": ["Аптека", "Врач", "Спортзал"]
    }
    incomes = ["Зарплата", "Фриланс", "Кэшбэк", "Подарок"]
    
    data = []
    # Генерируем данные за последние 3 месяца
    end_date = datetime.now()
    
    for i in range(60): # 60 случайных операций
        is_income = random.random() < 0.15 # 15% доходов
        days_ago = random.randint(0, 90)
        date_str = (end_date - timedelta(days=days_ago)).strftime("%d.%m.%Y")
        
        if is_income:
            title = random.choice(incomes)
            category = "Доход"
            amount = random.choice([30000, 50000, 80000, 5000, 1500])
            icon = "💰"
        else:
            category = random.choice(list(categories.keys()))
            title = random.choice(categories[category])
            amount = random.randint(200, 15000)
            icon = "💸"
            
        data.append({
            "title": title, "category": category, "amount": amount,
            "date": date_str, "isIncome": is_income, "icon": icon
        })
        
    # Сортируем по дате (новые сверху)
    data.sort(key=lambda x: datetime.strptime(x["date"], "%d.%m.%Y"), reverse=True)
    
    with open("data.json", "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=4)
    print("Сгенерированы тестовые данные в data.json")

class TransactionModel(QAbstractListModel):
    TitleRole = Qt.ItemDataRole.UserRole + 1
    CategoryRole = Qt.ItemDataRole.UserRole + 2
    AmountRole = Qt.ItemDataRole.UserRole + 3
    DateRole = Qt.ItemDataRole.UserRole + 4
    IsIncomeRole = Qt.ItemDataRole.UserRole + 5
    IconRole = Qt.ItemDataRole.UserRole + 6

    def __init__(self):
        super().__init__()
        self._data = []
        self.load_data()

    def rowCount(self, parent=QModelIndex()):
        return len(self._data)

    def data(self, index, role=Qt.ItemDataRole.DisplayRole):
        if 0 <= index.row() < self.rowCount():
            item = self._data[index.row()]
            if role == self.TitleRole: return item.get("title", "")
            if role == self.CategoryRole: return item.get("category", "")
            if role == self.AmountRole: return item.get("amount", 0.0)
            if role == self.DateRole: return item.get("date", "")
            if role == self.IsIncomeRole: return item.get("isIncome", False)
            if role == self.IconRole: return item.get("icon", "💸")
        return None

    def roleNames(self):
        return {
            self.TitleRole: b"title", self.CategoryRole: b"category",
            self.AmountRole: b"amount", self.DateRole: b"date",
            self.IsIncomeRole: b"isIncome", self.IconRole: b"icon"
        }

    @pyqtSlot(str, str, float, str, bool, str)
    def addTransaction(self, title, category, amount, date, is_income, icon):
        self.beginInsertRows(QModelIndex(), 0, 0) # Вставляем в начало
        self._data.insert(0, {
            "title": title, "category": category, "amount": amount,
            "date": date, "isIncome": is_income, "icon": icon
        })
        self.endInsertRows()
        self.save_data()

    def load_data(self):
        if os.path.exists("data.json"):
            try:
                with open("data.json", "r", encoding="utf-8") as f:
                    self._data = json.load(f)
            except Exception as e:
                print("Ошибка загрузки:", e)

    def save_data(self):
        try:
            with open("data.json", "w", encoding="utf-8") as f:
                json.dump(self._data, f, ensure_ascii=False, indent=4)
        except Exception as e:
            print("Ошибка сохранения:", e)

class FilterProxyModel(QSortFilterProxyModel):
    filterType = pyqtSignal() # Сигнал для обновления QML
    searchText = ""

    def __init__(self, source_model):
        super().__init__()
        self.setSourceModel(source_model)
        self.current_filter = "all" # all, income, expense

    @pyqtSlot(str)
    def setFilter(self, filter_type):
        self.current_filter = filter_type
        self.invalidateFilter()

    @pyqtSlot(str)
    def setSearchText(self, text):
        self.searchText = text.lower()
        self.invalidateFilter()

    def filterAcceptsRow(self, source_row, source_parent):
        index = self.sourceModel().index(source_row, 0, source_parent)
        if not index.isValid():
            return False

        is_income = self.sourceModel().data(index, TransactionModel.IsIncomeRole)
        title = self.sourceModel().data(index, TransactionModel.TitleRole).lower()
        category = self.sourceModel().data(index, TransactionModel.CategoryRole).lower()

        # Фильтр по вкладке
        if self.current_filter == "income" and not is_income: return False
        if self.current_filter == "expense" and is_income: return False

        # Фильтр по поиску
        if self.searchText:
            if self.searchText not in title and self.searchText not in category:
                return False

        return True

    @pyqtSlot(result=int)
    def count(self):
        return self.rowCount()

# --- Класс-мост ---
class Backend(QObject):
    totalIncomeChanged = pyqtSignal()
    totalExpenseChanged = pyqtSignal()
    balanceChanged = pyqtSignal()

    def __init__(self, model, proxy_model):
        super().__init__()
        self._model = model
        self._proxy = proxy_model

    @pyqtProperty(QObject, constant=True)
    def transactions(self):
        return self._proxy # Отдаем в QML именно отфильтрованную модель

    @pyqtProperty(float, notify=totalIncomeChanged)
    def totalIncome(self):
        return sum(t["amount"] for t in self._model._data if t["isIncome"])

    @pyqtProperty(float, notify=totalExpenseChanged)
    def totalExpense(self):
        return sum(t["amount"] for t in self._model._data if not t["isIncome"])

    @pyqtProperty(float, notify=balanceChanged)
    def balance(self):
        return self.totalIncome - self.totalExpense

    @pyqtSlot(str, str, float, bool)
    def add(self, title, category, amount, is_income):
        date_str = datetime.now().strftime("%d.%m.%Y")
        icon = "💰" if is_income else "💸"
        self._model.addTransaction(title, category, amount, date_str, is_income, icon)
        
        self.totalIncomeChanged.emit()
        self.totalExpenseChanged.emit()
        self.balanceChanged.emit()

    @pyqtProperty('QVariantMap', notify=totalExpenseChanged)
    def expensesByCategory(self):
        categories = {}
        for t in self._model._data:
            if not t["isIncome"]:
                cat = t.get("category", "Прочее")
                categories[cat] = categories.get(cat, 0.0) + t["amount"]
        return categories

if __name__ == "__main__":
    generate_test_data() # Вызываем генератор
    
    app = QApplication(sys.argv)
    
    model = TransactionModel()
    proxy = FilterProxyModel(model)
    backend = Backend(model, proxy)
    
    engine = QQmlApplicationEngine()
    engine.rootContext().setContextProperty("backend", backend)
    engine.rootContext().setContextProperty("proxy", proxy) # Передаем прокси для фильтров
    
    engine.load("main.qml")
    
    if not engine.rootObjects():
        sys.exit(-1)
        
    sys.exit(app.exec())