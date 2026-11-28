<template>
  <div class="space-y-8 max-w-5xl mx-auto">
    <!-- Навигация назад -->
    <div class="flex items-center justify-between">
      <router-link
        to="/"
        class="inline-flex items-center gap-2 text-sm font-medium text-slate-600 dark:text-slate-300 hover:text-slate-900 dark:hover:text-slate-100 transition"
      >
        <ArrowLeft class="w-4 h-4" />
        <span>Ко всем заказам</span>
      </router-link>

      <button
        @click="loadOrder"
        title="Обновить"
        class="p-2 rounded-xl text-slate-400 hover:text-slate-700 dark:hover:text-slate-200 hover:bg-slate-100 dark:hover:bg-slate-800 transition cursor-pointer"
      >
        <RefreshCw class="w-4 h-4" :class="{ 'animate-spin': loading }" />
      </button>
    </div>

    <!-- Загрузка -->
    <div v-if="loading && !orderDetail" class="flex justify-center items-center py-24">
      <Loader2 class="w-8 h-8 text-[#274eac] animate-spin" />
    </div>

    <!-- Ошибка -->
    <div v-else-if="error" class="p-6 rounded-2xl bg-rose-50 dark:bg-rose-950/40 border border-rose-200 dark:border-rose-900/60 text-rose-700 dark:text-rose-300 text-sm flex items-center gap-3">
      <AlertCircle class="w-5 h-5 shrink-0 text-rose-500" />
      <span>{{ error }}</span>
    </div>

    <div v-else-if="orderDetail" class="space-y-8">
      <!-- Шапка заказа -->
      <div class="bg-white dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800 rounded-3xl p-6 sm:p-8 shadow-xs space-y-6">
        <div class="flex flex-col sm:flex-row sm:items-start sm:justify-between gap-4">
          <div class="space-y-1.5">
            <div class="flex flex-wrap items-center gap-2">
              <span class="text-xs font-bold text-slate-400 dark:text-slate-500">Заказ #{{ orderDetail.order.id }}</span>
              <span
                class="px-2.5 py-0.5 rounded-full text-xs font-semibold"
                :class="
                  isOrderClosed
                    ? 'bg-slate-100 dark:bg-slate-800 text-slate-600 dark:text-slate-300 border border-slate-200 dark:border-slate-700'
                    : 'bg-emerald-50 dark:bg-emerald-950/40 text-emerald-700 dark:text-emerald-300 border border-emerald-200 dark:border-emerald-800/60'
                "
              >
                {{ isOrderClosed ? 'Заказ завершён' : 'Заказ активен' }}
              </span>

              <span
                v-if="!isOrderClosed"
                class="px-2.5 py-0.5 rounded-full text-xs font-semibold"
                :class="
                  isOrderAccepting
                    ? 'bg-emerald-50 dark:bg-emerald-950/40 text-emerald-700 dark:text-emerald-300 border border-emerald-200 dark:border-emerald-800/60'
                    : 'bg-amber-50 dark:bg-amber-950/40 text-amber-700 dark:text-amber-300 border border-amber-200 dark:border-amber-800/60'
                "
              >
                {{ isOrderAccepting ? 'Приём блюд открыт' : 'Приём приостановлен' }}
              </span>
            </div>

            <div class="flex items-center gap-3">
              <div class="w-10 h-10 rounded-2xl bg-slate-50 dark:bg-slate-800 border border-slate-200/80 dark:border-slate-700 flex items-center justify-center shrink-0 overflow-hidden">
                <img
                  v-if="orderDetail.order.restaurant.websiteUrl"
                  :src="getFaviconUrl(orderDetail.order.restaurant.websiteUrl)"
                  alt=""
                  class="w-full h-full object-cover"
                  @error="($event.target as HTMLElement).style.display = 'none'"
                />
                <UtensilsCrossed v-else class="w-5 h-5 text-slate-400" />
              </div>

              <h1 class="text-2xl sm:text-3xl font-extrabold text-slate-900 dark:text-slate-100 tracking-tight">
                {{ orderDetail.order.restaurant.name }}
              </h1>
              <a
                v-if="orderDetail.order.restaurant.websiteUrl"
                :href="orderDetail.order.restaurant.websiteUrl"
                target="_blank"
                rel="noopener noreferrer"
                class="text-[#274eac] dark:text-blue-400 hover:text-[#1f3f8d] dark:hover:text-blue-300 p-1.5 rounded-lg hover:bg-[#eff4fe] dark:hover:bg-blue-950/50 transition"
                title="Перейти на сайт ресторана"
              >
                <ExternalLink class="w-5 h-5" />
              </a>
            </div>

            <div class="flex flex-wrap items-center gap-4 text-xs text-slate-500 dark:text-slate-400 pt-1">
              <div class="flex items-center gap-2">
                <UserAvatar
                  :src="orderDetail.order.createdBy.avatarUrl"
                  :name="orderDetail.order.createdBy.fullName"
                  size-class="w-5 h-5"
                />
                <span>Организатор: <strong class="text-slate-700 dark:text-slate-200">{{ orderDetail.order.createdBy.fullName }}</strong></span>
              </div>
              <div class="flex items-center gap-1.5">
                <Clock class="w-3.5 h-3.5 text-slate-400" />
                <span>Дедлайн: <strong class="text-slate-700 dark:text-slate-200">{{ formatDateTime(orderDetail.order.deadlineTime) }}</strong></span>
                <span
                  class="ml-1 px-2 py-0.5 rounded font-medium"
                  :class="isDeadlinePassed(orderDetail.order.deadlineTime) ? 'bg-rose-50 dark:bg-rose-950/50 text-rose-600 dark:text-rose-400' : 'bg-blue-50 dark:bg-blue-950/50 text-blue-700 dark:text-blue-300'"
                >
                  {{ formatTimeRemaining(orderDetail.order.deadlineTime) }}
                </span>
              </div>
            </div>
          </div>

          <!-- Панель управления организатора -->
          <div v-if="isCreator && !isOrderClosed" class="flex flex-wrap items-center gap-2.5 self-start sm:self-auto">
            <button
              @click="toggleAccepting"
              class="px-4 py-2 rounded-xl text-xs font-semibold border transition cursor-pointer"
              :class="
                isOrderAccepting
                  ? 'border-amber-200 dark:border-amber-800 bg-amber-50 dark:bg-amber-950/40 hover:bg-amber-100 dark:hover:bg-amber-900/60 text-amber-800 dark:text-amber-200'
                  : 'border-emerald-200 dark:border-emerald-800 bg-emerald-50 dark:bg-emerald-950/40 hover:bg-emerald-100 dark:hover:bg-emerald-900/60 text-emerald-800 dark:text-emerald-200'
              "
            >
              {{ isOrderAccepting ? 'Приостановить приём' : 'Возобновить приём' }}
            </button>

            <button
              @click="openCloseModal"
              class="px-4 py-2 rounded-xl text-xs font-semibold bg-rose-600 hover:bg-rose-700 text-white shadow-xs transition active:scale-95 cursor-pointer"
            >
              Завершить заказ
            </button>
          </div>
        </div>

        <!-- Сводка сумм -->
        <div class="grid grid-cols-2 sm:grid-cols-4 gap-4 p-4 rounded-2xl bg-slate-50 dark:bg-slate-800/50 border border-slate-100 dark:border-slate-800">
          <div>
            <div class="text-xs text-slate-500 dark:text-slate-400">Сумма блюд</div>
            <div class="text-lg font-bold text-slate-900 dark:text-slate-100 mt-0.5">
              {{ formatPrice(orderDetail.totalAmount) }}
            </div>
          </div>
          <div>
            <div class="text-xs text-slate-500 dark:text-slate-400">Доставка</div>
            <div class="text-lg font-bold text-slate-900 dark:text-slate-100 mt-0.5">
              {{ formatPrice(orderDetail.totalDeliveryCost) }}
            </div>
          </div>
          <div>
            <div class="text-xs text-slate-500 dark:text-slate-400">Итого с доставкой</div>
            <div class="text-lg font-bold text-[#274eac] dark:text-blue-400 mt-0.5">
              {{ formatPrice(orderDetail.totalAmount + orderDetail.totalDeliveryCost) }}
            </div>
          </div>
          <div>
            <div class="text-xs text-slate-500 dark:text-slate-400">Участников</div>
            <div class="text-lg font-bold text-slate-900 dark:text-slate-100 mt-0.5">
              {{ orderDetail.userSummaries.length }}
            </div>
          </div>
        </div>

        <!-- Реквизиты и комментарий -->
        <div v-if="orderDetail.order.paymentData || orderDetail.order.comment || (isCreator && !isOrderClosed)" class="grid grid-cols-1 md:grid-cols-2 gap-4 pt-2">
          <!-- Реквизиты оплаты -->
          <div
            v-if="orderDetail.order.paymentData"
            class="p-4 rounded-2xl bg-[#eff4fe] dark:bg-blue-950/40 border border-[#bfdbfe] dark:border-blue-900/60 flex items-start justify-between gap-3"
          >
            <div class="space-y-1">
              <div class="text-xs font-bold text-[#183375] dark:text-blue-200 flex items-center gap-1.5">
                <CreditCard class="w-4 h-4 text-[#274eac] dark:text-blue-400" />
                <span>Реквизиты для перевода</span>
              </div>
              <div class="text-sm font-semibold text-slate-900 dark:text-slate-100 select-all font-mono">
                {{ orderDetail.order.paymentData }}
              </div>
            </div>
            <button
              @click="copyPaymentData"
              class="shrink-0 p-2 rounded-xl bg-white dark:bg-slate-800 hover:bg-[#dbeafe] dark:hover:bg-blue-900/60 text-[#274eac] dark:text-blue-300 border border-[#bfdbfe] dark:border-blue-800 shadow-2xs transition active:scale-95 cursor-pointer"
              title="Скопировать реквизиты"
            >
              <Copy class="w-4 h-4" />
            </button>
          </div>

          <!-- Комментарий организатора -->
          <div
            v-if="orderDetail.order.comment || (isCreator && !isOrderClosed)"
            class="p-4 rounded-2xl bg-slate-50 dark:bg-slate-800/50 border border-slate-200/80 dark:border-slate-800 space-y-1.5 flex flex-col justify-between"
          >
            <div>
              <div class="text-xs font-bold text-slate-600 dark:text-slate-300 flex items-center justify-between">
                <div class="flex items-center gap-1.5">
                  <MessageSquare class="w-4 h-4 text-slate-500 dark:text-slate-400" />
                  <span>Комментарий</span>
                </div>
                <button
                  v-if="isCreator && !isOrderClosed"
                  @click="openEditCommentModal"
                  class="p-1 rounded-lg text-slate-400 hover:text-[#274eac] dark:hover:text-blue-400 hover:bg-slate-200/60 dark:hover:bg-slate-700/60 transition cursor-pointer"
                  title="Изменить комментарий"
                >
                  <Pencil class="w-3.5 h-3.5" />
                </button>
              </div>
              <p v-if="orderDetail.order.comment" class="text-xs sm:text-sm text-slate-700 dark:text-slate-300 mt-1 whitespace-pre-wrap">
                {{ orderDetail.order.comment }}
              </p>
              <p v-else class="text-xs text-slate-400 dark:text-slate-500 italic mt-1">
                Комментарий не указан. Нажмите на значок карандаша, чтобы добавить.
              </p>
            </div>
          </div>
        </div>
      </div>

      <!-- Секция добавления позиций (если заказ открыт для приема) -->
      <section
        v-if="!isOrderClosed && isOrderAccepting"
        class="bg-white dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800 rounded-3xl p-6 sm:p-8 shadow-xs space-y-5"
      >
        <div class="flex flex-wrap items-center justify-between gap-3">
          <div class="flex items-center gap-3">
            <div class="w-10 h-10 rounded-xl bg-[#274eac] text-white flex items-center justify-center shrink-0 shadow-sm">
              <Plus class="w-5 h-5" />
            </div>
            <div>
              <h2 class="text-lg font-bold text-slate-900 dark:text-slate-100">
                {{ restaurantMenu.length > 0 ? 'Выбрать блюдо из меню' : 'Добавить блюдо в заказ' }}
              </h2>
              <p class="text-xs text-slate-500 dark:text-slate-400">
                {{ restaurantMenu.length > 0 ? 'Выберите позицию из официального меню ресторана' : 'Укажите название и стоимость блюда' }}
              </p>
            </div>
          </div>
          <div
            v-if="loadingMenu"
            class="inline-flex items-center gap-2 px-3 py-1.5 text-xs font-medium rounded-xl bg-blue-50/70 dark:bg-blue-950/40 text-[#274eac] dark:text-blue-300 border border-blue-200/60 dark:border-blue-900/40 animate-pulse"
          >
            <Loader2 class="w-3.5 h-3.5 animate-spin" />
            <span>Загрузка меню ресторана...</span>
          </div>
        </div>

        <!-- 1. Для ресторанов С МЕНЮ: выбор только из меню (произвольный ввод убран) -->
        <div v-if="restaurantMenu.length > 0" class="space-y-4 pt-1">
          <div class="flex flex-col sm:flex-row items-stretch sm:items-center gap-3">
            <!-- Быстрый поиск по меню ресторана с выпадающим списком -->
            <div class="relative flex-1">
              <Search class="w-4 h-4 text-slate-400 absolute left-3.5 top-1/2 -translate-y-1/2 pointer-events-none" />
              <input
                v-model="menuQuickSearch"
                type="text"
                placeholder="Поиск по меню ресторана (например, Шаурма, Пицца, Роллини)..."
                @focus="showMenuQuickDropdown = true"
                @blur="onQuickSearchBlur"
                autocomplete="off"
                class="w-full pl-10 pr-9 py-2.5 rounded-xl border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-800 text-slate-900 dark:text-slate-100 placeholder-slate-400 dark:placeholder-slate-500 focus:outline-none focus:ring-2 focus:ring-[#274eac]/20 focus:border-[#274eac] text-sm"
              />
              <button
                v-if="menuQuickSearch"
                type="button"
                @mousedown.prevent="menuQuickSearch = ''"
                class="absolute right-3 top-1/2 -translate-y-1/2 text-slate-400 hover:text-slate-600 dark:hover:text-slate-200 cursor-pointer p-0.5"
              >
                <X class="w-3.5 h-3.5" />
              </button>

              <!-- Выпадающий список поиска по меню -->
              <div
                v-if="showMenuQuickDropdown && quickSearchResults.length > 0"
                class="absolute left-0 right-0 top-full mt-1.5 z-40 bg-white dark:bg-slate-800 border border-slate-200 dark:border-slate-700 rounded-2xl shadow-xl overflow-hidden divide-y divide-slate-100 dark:divide-slate-700/60 animate-in fade-in slide-in-from-top-1 duration-150"
              >
                <div class="px-3.5 py-2 bg-slate-50 dark:bg-slate-900/40 text-[11px] font-semibold text-slate-400 uppercase tracking-wider flex items-center justify-between">
                  <span>{{ menuQuickSearch ? `Найдено в меню (${quickSearchResults.length})` : 'Популярные блюда из меню' }}</span>
                  <span>Нажмите для выбора</span>
                </div>
                <div class="max-h-80 overflow-y-auto divide-y divide-slate-100 dark:divide-slate-700/60">
                  <button
                    v-for="dish in quickSearchResults"
                    :key="dish.externalId || dish.title"
                    type="button"
                    @mousedown.prevent="handleQuickPickDish(dish)"
                    class="w-full px-3.5 py-2.5 text-left hover:bg-blue-50 dark:hover:bg-blue-950/50 flex items-center justify-between gap-3 transition cursor-pointer group"
                  >
                    <div class="flex items-center gap-3 min-w-0">
                      <img
                        v-if="dish.imageUrl"
                        :src="dish.imageUrl"
                        :alt="dish.title || dish.name"
                        class="w-10 h-10 rounded-xl object-cover bg-slate-100 dark:bg-slate-700 shrink-0"
                        loading="lazy"
                      />
                      <div v-else class="w-10 h-10 rounded-xl bg-slate-100 dark:bg-slate-700 flex items-center justify-center shrink-0 text-slate-400">
                        <UtensilsCrossed class="w-4 h-4" />
                      </div>
                      <div class="min-w-0">
                        <div class="text-sm font-medium text-slate-900 dark:text-slate-100 truncate group-hover:text-[#274eac] dark:group-hover:text-blue-300">
                          {{ dish.title || dish.name }}
                        </div>
                        <div class="text-xs text-slate-400 flex items-center gap-2">
                          <span v-if="dish.category" class="font-medium text-slate-500 dark:text-slate-400">{{ dish.category }}</span>
                          <span v-if="dish.weight" class="text-slate-400">· {{ dish.weight }}</span>
                          <span
                            v-if="(dish.variants && dish.variants.length > 0) || (dish.optionCategories && dish.optionCategories.length > 0)"
                            class="px-1.5 py-0.2 rounded text-[10px] font-medium bg-blue-50 text-blue-600 dark:bg-blue-950/60 dark:text-blue-300"
                          >
                            Опции
                          </span>
                        </div>
                      </div>
                    </div>
                    <div class="text-right shrink-0">
                      <div class="text-sm font-bold font-mono text-[#274eac] dark:text-blue-400">
                        {{ dish.price }} ₽
                      </div>
                      <span class="text-[11px] text-slate-400 group-hover:text-[#274eac] dark:group-hover:text-blue-300">
                        {{ (dish.variants && dish.variants.length > 0) || (dish.optionCategories && dish.optionCategories.length > 0) ? 'Настроить →' : 'Добавить +' }}
                      </span>
                    </div>
                  </button>
                </div>
              </div>
            </div>

            <button
              type="button"
              @click="showMenuCatalogModal = true"
              class="inline-flex items-center justify-center gap-2 px-5 py-2.5 rounded-xl bg-[#274eac] hover:bg-[#1f3f8d] text-white font-medium text-sm shadow-sm transition active:scale-95 cursor-pointer shrink-0"
            >
              <BookOpen class="w-4 h-4" />
              <span>Каталог ресторана</span>
            </button>
          </div>

          <!-- Быстрые категории ресторана -->
          <div v-if="catalogCategories.length > 2" class="flex items-center gap-1.5 overflow-x-auto pb-1 text-xs no-scrollbar">
            <span class="text-slate-400 text-[11px] font-medium mr-1 shrink-0">Категории:</span>
            <button
              v-for="cat in catalogCategories.slice(1)"
              :key="cat"
              type="button"
              @click="openCatalogWithCategory(cat)"
              class="px-2.5 py-1 rounded-xl bg-slate-100 hover:bg-slate-200 dark:bg-slate-800 dark:hover:bg-slate-700 text-slate-600 dark:text-slate-300 transition cursor-pointer shrink-0 font-medium"
            >
              {{ cat }}
            </button>
          </div>
        </div>

        <!-- 2. Пока меню загружается -->
        <div
          v-else-if="loadingMenu"
          class="flex items-center justify-center gap-3 py-8 rounded-2xl bg-slate-50 dark:bg-slate-800/40 border border-slate-200/60 dark:border-slate-800 text-slate-500 animate-pulse text-sm"
        >
          <Loader2 class="w-5 h-5 animate-spin text-[#274eac] dark:text-blue-400" />
          <span>Загружается меню ресторана...</span>
        </div>

        <!-- 3. Для ресторанов БЕЗ МЕНЮ: произвольный ручной ввод блюд -->
        <form
          v-else
          @submit.prevent="submitManualItem"
          class="space-y-3 pt-1"
        >
          <div class="grid grid-cols-1 sm:grid-cols-12 gap-3 items-end">
            <div class="sm:col-span-7">
              <label class="block text-xs font-semibold uppercase tracking-wider text-slate-600 dark:text-slate-400 mb-1.5">
                Название блюда
              </label>
              <input
                v-model="manualItemDescription"
                type="text"
                required
                placeholder="Например, Обед, Пицца, Бургер"
                class="w-full px-4 py-2.5 rounded-xl border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-800 text-slate-900 dark:text-slate-100 placeholder-slate-400 dark:placeholder-slate-500 focus:outline-none focus:ring-2 focus:ring-[#274eac]/20 focus:border-[#274eac] text-sm"
              />
            </div>

            <div class="sm:col-span-3">
              <label class="block text-xs font-semibold uppercase tracking-wider text-slate-600 dark:text-slate-400 mb-1.5">
                Цена (₽)
              </label>
              <input
                v-model.number="manualPrice"
                type="number"
                min="0"
                step="1"
                required
                placeholder="590"
                class="w-full px-4 py-2.5 rounded-xl border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-800 text-slate-900 dark:text-slate-100 placeholder-slate-400 dark:placeholder-slate-500 focus:outline-none focus:ring-2 focus:ring-[#274eac]/20 focus:border-[#274eac] text-sm"
              />
            </div>

            <div class="sm:col-span-2">
              <button
                type="submit"
                :disabled="addingItem"
                class="w-full py-2.5 px-4 bg-[#274eac] hover:bg-[#1f3f8d] text-white font-medium text-sm rounded-xl shadow-sm transition active:scale-95 disabled:opacity-50 cursor-pointer flex items-center justify-center gap-1.5"
              >
                <Loader2 v-if="addingItem" class="w-4 h-4 animate-spin" />
                <Plus v-else class="w-4 h-4" />
                <span>Добавить</span>
              </button>
            </div>
          </div>

          <!-- Подсказки из предыдущих заказов по текущему ресторану -->
          <div v-if="filteredSuggestions.length > 0" class="pt-1">
            <div class="flex items-center gap-1.5 text-xs font-medium text-slate-500 dark:text-slate-400 mb-2">
              <History class="w-3.5 h-3.5 text-[#274eac] dark:text-blue-400" />
              <span>Ранее вы заказывали здесь:</span>
            </div>
            <div class="flex flex-wrap gap-1.5 max-h-28 overflow-y-auto pr-1">
              <button
                v-for="dish in filteredSuggestions"
                :key="dish.itemDescription"
                type="button"
                @click="applySuggestion(dish)"
                class="group inline-flex items-center gap-2 px-3 py-1.5 text-xs rounded-xl border border-slate-200 dark:border-slate-700/80 bg-slate-50 dark:bg-slate-800/60 hover:bg-[#eff4fe] hover:border-[#bfdbfe] dark:hover:bg-blue-950/50 dark:hover:border-blue-800/80 text-slate-700 dark:text-slate-300 hover:text-[#274eac] dark:hover:text-blue-300 transition-all cursor-pointer shadow-2xs"
                :title="`Выбрать «${dish.itemDescription}» (${dish.price ? dish.price + ' ₽' : 'цена не указана'})`"
              >
                <span class="font-medium group-hover:underline decoration-[#274eac]/40 underline-offset-2">
                  {{ dish.itemDescription }}
                </span>
                <span
                  v-if="dish.price"
                  class="px-1.5 py-0.5 rounded-md bg-white dark:bg-slate-700/70 text-slate-500 dark:text-slate-400 group-hover:bg-[#dbeafe] group-hover:text-[#183375] dark:group-hover:bg-blue-900/60 dark:group-hover:text-blue-200 font-semibold font-mono text-[11px] border border-slate-200/60 dark:border-slate-600/60"
                >
                  {{ dish.price }} ₽
                </span>
              </button>
            </div>
          </div>
        </form>
      </section>

      <!-- Список участников и их блюд -->
      <section class="space-y-4">
        <div class="flex items-center justify-between">
          <h2 class="text-xl font-bold text-slate-900 dark:text-slate-100 tracking-tight flex items-center gap-2">
            <Users class="w-5 h-5 text-[#274eac] dark:text-blue-400" />
            <span>Участники заказа ({{ orderDetail.userSummaries.length }})</span>
          </h2>
        </div>

        <div v-if="!orderDetail.userSummaries.length" class="bg-white dark:bg-slate-900/60 border border-dashed border-slate-300 dark:border-slate-800 rounded-3xl p-12 text-center text-slate-400 dark:text-slate-500">
          <UtensilsCrossed class="w-10 h-10 mx-auto mb-2 text-slate-300 dark:text-slate-600" />
          <div class="font-medium">В этом заказе пока нет добавленных блюд</div>
        </div>

        <div v-else class="space-y-4">
          <div
            v-for="userSummary in sortedUserSummaries"
            :key="userSummary.userId"
            :data-my-order-card="userSummary.userId === authStore.user?.id ? 'true' : undefined"
            class="bg-white dark:bg-slate-900 border rounded-2xl shadow-xs overflow-hidden transition"
            :class="[
              userSummary.userId === authStore.user?.id
                ? 'border-[#274eac]/60 dark:border-blue-500/60 ring-2 ring-[#274eac]/10 dark:ring-blue-500/20'
                : 'border-slate-200/80 dark:border-slate-800',
              userSummary.userId === authStore.user?.id && landingPulse ? 'order-land-pulse' : '',
            ]"
          >
            <!-- Шапка карточки участника -->
            <div
              class="px-5 py-4 border-b border-slate-100 dark:border-slate-800 flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3"
              :class="
                userSummary.userId === authStore.user?.id
                  ? 'bg-blue-50/50 dark:bg-blue-950/30'
                  : 'bg-slate-50/70 dark:bg-slate-800/60'
              "
            >
              <div class="flex items-center gap-3">
                <UserAvatar
                  :src="userSummary.avatarUrl"
                  :name="userSummary.userFullName"
                  size-class="w-10 h-10"
                  rounded-class="rounded-xl"
                  border-class="ring-1 ring-slate-200/80 dark:ring-slate-700"
                />
                <div>
                  <div class="flex items-center gap-2">
                    <span class="font-bold text-slate-900 dark:text-slate-100 text-sm sm:text-base">
                      {{ userSummary.userFullName }}
                    </span>
                    <span
                      v-if="userSummary.userId === authStore.user?.id"
                      class="px-2.5 py-0.5 rounded-full text-[11px] bg-[#eff4fe] dark:bg-blue-950/80 text-[#274eac] dark:text-blue-300 font-bold border border-[#bfdbfe] dark:border-blue-800/60"
                    >
                      Ваш заказ
                    </span>
                  </div>
                  <div class="text-xs text-slate-500 dark:text-slate-400">
                    Блюд: {{ userSummary.items.length }}
                    <template v-if="userSummary.deliveryCost > 0">
                      · Доставка: {{ formatPrice(userSummary.deliveryCost) }}
                    </template>
                  </div>
                </div>
              </div>

              <!-- Сумма и действия -->
              <div class="flex flex-wrap items-center gap-3 self-end sm:self-auto">
                <div class="text-right">
                  <div class="text-xs text-slate-400 dark:text-slate-500">
                    {{ userSummary.deliveryCost > 0 ? 'Итого с доставкой' : 'Итого' }}
                  </div>
                  <div class="text-base font-extrabold text-slate-900 dark:text-slate-100">
                    {{ formatPrice(userSummary.totalAmount) }}
                  </div>
                </div>

                <!-- Блок действий создателя сбора (isCreator) -->
                <div v-if="isCreator" class="flex items-center gap-2 pl-2 border-l border-slate-200 dark:border-slate-700">
                  <!-- Если оплата проверена -->
                  <label
                    v-if="userSummary.allPaidVerified ?? userSummary.paymentVerified"
                    class="inline-flex items-center gap-1.5 px-2.5 py-1 text-xs font-semibold rounded-lg border transition cursor-pointer select-none bg-emerald-100/80 dark:bg-emerald-950/70 border-emerald-300 dark:border-emerald-700 text-emerald-900 dark:text-emerald-200"
                    title="Оплата проверена создателем. Нажмите, чтобы снять отметку"
                  >
                    <input
                      type="checkbox"
                      checked
                      @change="toggleUserPaymentVerified(userSummary.userId)"
                      class="w-3.5 h-3.5 rounded text-emerald-600 focus:ring-emerald-500 border-slate-300 dark:border-slate-600 dark:bg-slate-900 cursor-pointer accent-emerald-600"
                    />
                    <CheckCheck class="w-3.5 h-3.5 text-emerald-600 dark:text-emerald-400" />
                    <span>Оплата проверена</span>
                  </label>

                  <!-- Если оплата ожидает проверки (участник отметил оплату) — интерактивная кнопка подтверждения для создателя! -->
                  <button
                    v-else-if="userSummary.allPaid"
                    @click="toggleUserPaymentVerified(userSummary.userId)"
                    class="inline-flex items-center gap-1.5 px-2.5 py-1 text-xs font-semibold rounded-lg transition cursor-pointer bg-amber-50 hover:bg-amber-100 dark:bg-amber-950/60 dark:hover:bg-amber-900/60 text-amber-800 dark:text-amber-200 border border-amber-300 dark:border-amber-700 shadow-2xs active:scale-95"
                    title="Оплата ожидает проверки. Нажмите, чтобы подтвердить получение"
                  >
                    <Clock class="w-3.5 h-3.5 text-amber-600 dark:text-amber-400" />
                    <span>Ожидает проверки</span>
                    <span class="ml-1 px-1.5 py-0.5 rounded bg-emerald-600 hover:bg-emerald-700 text-white text-[10px] font-bold">Подтвердить ✓</span>
                  </button>

                  <!-- Если оплата еще не отмечена участником -->
                  <template v-else>
                    <!-- Кнопка «Оплатить все» для собственного заказа создателя -->
                    <button
                      v-if="userSummary.userId === authStore.user?.id"
                      @click="markUserPaid(userSummary.userId, $event)"
                      class="inline-flex items-center gap-1 px-2.5 py-1 text-xs font-semibold rounded-lg transition cursor-pointer bg-emerald-600 hover:bg-emerald-700 text-white shadow-xs"
                      title="Отметить свои позиции как оплаченные"
                    >
                      <CheckCircle2 class="w-3.5 h-3.5" />
                      <span>Оплатить все</span>
                    </button>

                    <!-- Чекбокс подтверждения оплаты для создателя (если перевели напрямую) -->
                    <label
                      class="inline-flex items-center gap-1.5 px-2.5 py-1 text-xs font-semibold rounded-lg border transition cursor-pointer select-none bg-white dark:bg-slate-800/80 border-slate-300 dark:border-slate-700 text-slate-700 dark:text-slate-300 hover:bg-slate-100 dark:hover:bg-slate-700/60"
                      title="Создатель: подтвердить поступление оплаты"
                    >
                      <input
                        type="checkbox"
                        :checked="false"
                        @change="toggleUserPaymentVerified(userSummary.userId)"
                        class="w-3.5 h-3.5 rounded text-emerald-600 focus:ring-emerald-500 border-slate-300 dark:border-slate-600 dark:bg-slate-900 cursor-pointer accent-emerald-600"
                      />
                      <span>Оплата проверена</span>
                    </label>
                  </template>

                  <!-- Кнопка «В чек все» для создателя -->
                  <button
                    @click="markUserAdded(userSummary.userId)"
                    class="px-2.5 py-1 text-xs font-semibold rounded-lg transition cursor-pointer"
                    :class="userSummary.allAdded ? 'bg-blue-100 dark:bg-blue-950/60 text-blue-800 dark:text-blue-300' : 'bg-slate-200 dark:bg-slate-800 hover:bg-slate-300 dark:hover:bg-slate-700 text-slate-700 dark:text-slate-300'"
                    title="Отметить все позиции пользователя в чеке"
                  >
                    {{ userSummary.allAdded ? 'В чеке ✓' : 'В чек все' }}
                  </button>
                </div>

                <!-- Статус оплаты для обычного участника (НЕ создатель, но это ЕГО заказ) -->
                <div
                  v-else-if="userSummary.userId === authStore.user?.id"
                  class="flex items-center gap-1.5 pl-2 border-l border-slate-200 dark:border-slate-700"
                >
                  <span
                    v-if="userSummary.allPaidVerified ?? userSummary.paymentVerified"
                    class="inline-flex items-center gap-1 px-2.5 py-1 text-xs font-semibold rounded-lg bg-emerald-100 dark:bg-emerald-950/60 text-emerald-800 dark:text-emerald-300"
                  >
                    <CheckCheck class="w-3.5 h-3.5 text-emerald-600 dark:text-emerald-400" />
                    <span>Оплата проверена</span>
                  </span>
                  <span
                    v-else-if="userSummary.allPaid"
                    class="inline-flex items-center gap-1 px-2.5 py-1 text-xs font-semibold rounded-lg bg-amber-50 dark:bg-amber-950/40 text-amber-700 dark:text-amber-300 border border-amber-200 dark:border-amber-800"
                  >
                    <Clock class="w-3.5 h-3.5 text-amber-500" />
                    <span>Ожидает проверки</span>
                  </span>
                  <button
                    v-else
                    @click="markUserPaid(userSummary.userId, $event)"
                    class="inline-flex items-center gap-1 px-2.5 py-1 text-xs font-semibold rounded-lg transition cursor-pointer bg-emerald-600 hover:bg-emerald-700 text-white shadow-xs"
                    title="Отметить все свои позиции как оплаченные"
                  >
                    <CheckCircle2 class="w-3.5 h-3.5" />
                    <span>Оплатить все</span>
                  </button>
                </div>
              </div>
            </div>

            <!-- Список блюд этого участника -->
            <div class="divide-y divide-slate-100 dark:divide-slate-800">
              <div
                v-for="item in userSummary.items"
                :key="item.id"
                class="px-5 py-3.5 flex flex-col sm:flex-row sm:items-center justify-between gap-3 text-sm hover:bg-slate-50/40 dark:hover:bg-slate-800/40 transition"
              >
                <div class="space-y-1">
                  <div class="font-medium text-slate-900 dark:text-slate-100">
                    {{ item.itemDescription }}
                  </div>
                  <div class="text-xs text-slate-400 dark:text-slate-500 flex items-center gap-1.5">
                    <template v-if="item.deliveryCost > 0">
                      <span>{{ formatPrice(item.price) }}</span>
                      <span>+ {{ formatPrice(item.deliveryCost) }} дост.</span>
                      <span class="font-semibold text-slate-700 dark:text-slate-300">= {{ formatPrice(item.totalCost) }}</span>
                    </template>
                    <span v-else class="font-semibold text-slate-700 dark:text-slate-300">
                      {{ formatPrice(item.totalCost) }}
                    </span>
                  </div>
                </div>

                <!-- Правая часть: статусы и действия (видны ТОЛЬКО владельцу позиции или создателю сбора) -->
                <div
                  v-if="userSummary.userId === authStore.user?.id || isCreator"
                  class="flex flex-wrap items-center gap-2.5"
                >
                  <!-- 1. Контрол «В чеке» (виден только создателю) -->
                  <button
                    v-if="isCreator"
                    @click="toggleAdded(item.id)"
                    class="inline-flex items-center gap-1 px-2.5 py-1 rounded-lg text-xs font-semibold transition cursor-pointer"
                    :class="
                      (item.addedToRestaurantOrder ?? item.isAddedToRestaurantOrder)
                        ? 'bg-blue-100 dark:bg-blue-950/60 text-blue-800 dark:text-blue-300 hover:bg-blue-200 dark:hover:bg-blue-900/60'
                        : 'text-slate-400 dark:text-slate-500 hover:text-slate-700 dark:hover:text-slate-300 hover:bg-slate-100 dark:hover:bg-slate-800 border border-dashed border-slate-300 dark:border-slate-700'
                    "
                    :title="(item.addedToRestaurantOrder ?? item.isAddedToRestaurantOrder) ? 'Позиция в чеке. Нажмите, чтобы убрать' : 'Нажмите, чтобы отметить позицию в чеке ресторана'"
                  >
                    <CheckCircle2 v-if="item.addedToRestaurantOrder ?? item.isAddedToRestaurantOrder" class="w-3.5 h-3.5 text-blue-600 dark:text-blue-400" />
                    <Circle v-else class="w-3.5 h-3.5" />
                    <span>{{ (item.addedToRestaurantOrder ?? item.isAddedToRestaurantOrder) ? 'В чеке' : 'В чек' }}</span>
                  </button>

                  <!-- 2. Статус оплаты позиции (для владельца) -->
                  <template v-if="userSummary.userId === authStore.user?.id">
                    <span
                      v-if="item.paidVerified ?? item.isPaidVerified ?? item.paymentVerified"
                      class="inline-flex items-center gap-1 px-2 py-0.5 rounded text-xs font-medium bg-emerald-50 dark:bg-emerald-950/50 text-emerald-700 dark:text-emerald-300 border border-emerald-200/60 dark:border-emerald-800/60"
                      title="Оплата позиции проверена"
                    >
                      <CheckCheck class="w-3.5 h-3.5 text-emerald-600 dark:text-emerald-400" />
                      <span>Оплачено</span>
                    </span>

                    <button
                      v-else-if="item.paid ?? item.isPaid"
                      @click="togglePaid(item.id)"
                      class="inline-flex items-center gap-1 px-2 py-0.5 rounded text-xs font-medium bg-emerald-50 hover:bg-emerald-100 dark:bg-emerald-950/40 dark:hover:bg-emerald-900/60 text-emerald-700 dark:text-emerald-300 border border-emerald-200/60 dark:border-emerald-800/60 transition cursor-pointer"
                      title="Оплачено. Нажмите, чтобы изменить статус"
                    >
                      <CheckCircle2 class="w-3.5 h-3.5 text-emerald-600 dark:text-emerald-400" />
                      <span>Оплачено</span>
                    </button>

                    <button
                      v-else
                      @click="togglePaid(item.id, $event, true)"
                      class="inline-flex items-center gap-1 px-2.5 py-1 rounded-lg text-xs font-semibold bg-emerald-50 hover:bg-emerald-100 dark:bg-emerald-950/40 dark:hover:bg-emerald-900/50 text-emerald-700 dark:text-emerald-300 border border-emerald-200/70 dark:border-emerald-800/70 transition cursor-pointer"
                      title="Отметить как оплаченное"
                    >
                      <Circle class="w-3.5 h-3.5 text-emerald-600 dark:text-emerald-400" />
                      <span>Оплатить</span>
                    </button>
                  </template>

                  <!-- 4. Звёздочки рейтинга (только для владельца позиции и ТОЛЬКО после завершения заказа) -->
                  <div
                    v-if="userSummary.userId === authStore.user?.id && isOrderClosed"
                    class="flex items-center gap-0.5 pl-1"
                    title="Оцените блюдо"
                  >
                    <button
                      v-for="star in 5"
                      :key="star"
                      type="button"
                      @click="rateItem(item.id, star)"
                      class="p-0.5 transition cursor-pointer hover:scale-110"
                    >
                      <Star
                        class="w-3.5 h-3.5"
                        :class="
                          (item.rating || 0) >= star
                            ? 'text-amber-400 fill-amber-400'
                            : 'text-slate-200 dark:text-slate-700 hover:text-amber-300'
                        "
                      />
                    </button>
                  </div>

                  <!-- 5. Действия: редактирование (владелец) и удаление (владелец или создатель) -->
                  <div
                    v-if="canEditItem(item) || canDeleteItem(item)"
                    class="flex items-center gap-1 pl-1.5 border-l border-slate-200 dark:border-slate-700"
                  >
                    <button
                      v-if="canEditItem(item)"
                      @click="openEditModal(item)"
                      class="p-1 rounded-lg text-slate-400 hover:text-slate-700 dark:hover:text-slate-200 hover:bg-slate-100 dark:hover:bg-slate-800 transition cursor-pointer"
                      title="Редактировать блюдо"
                    >
                      <Pencil class="w-3.5 h-3.5" />
                    </button>
                    <button
                      v-if="canDeleteItem(item)"
                      @click="deleteItem(item.id)"
                      class="p-1 rounded-lg text-slate-400 hover:text-rose-600 dark:hover:text-rose-400 hover:bg-rose-50 dark:hover:bg-rose-950/50 transition cursor-pointer"
                      title="Удалить блюдо"
                    >
                      <Trash2 class="w-3.5 h-3.5" />
                    </button>
                  </div>
                </div>
              </div>
            </div>
          </div>
        </div>
      </section>
    </div>

    <!-- Модальное окно: Завершить заказ -->
    <div
      v-if="showCloseModal"
      class="fixed inset-0 z-50 flex items-center justify-center p-4 bg-slate-950/60 backdrop-blur-xs"
      @click.self="closeCloseModal"
    >
      <div class="bg-white dark:bg-slate-900 rounded-3xl max-w-md w-full p-6 sm:p-8 shadow-2xl border border-slate-100 dark:border-slate-800 space-y-5 animate-in fade-in zoom-in-95 duration-150">
        <div class="flex items-center justify-between">
          <h3 class="text-lg font-bold text-slate-900 dark:text-slate-100">Завершить заказ</h3>
          <button @click="closeCloseModal" class="p-1 rounded-lg text-slate-400 hover:text-slate-600 dark:hover:text-slate-200 hover:bg-slate-100 dark:hover:bg-slate-800 transition cursor-pointer">
            ✕
          </button>
        </div>

        <p class="text-xs text-slate-500 dark:text-slate-400">
          При завершении заказа новые позиции приниматься не будут. Стоимость доставки будет равномерно распределена между участниками.
        </p>

        <div>
          <label class="block text-xs font-semibold uppercase tracking-wider text-slate-600 dark:text-slate-400 mb-1.5">
            Стоимость доставки (₽)
          </label>
          <input
            v-model.number="closeDeliveryCost"
            type="number"
            min="0"
            step="1"
            class="w-full px-4 py-2.5 rounded-xl border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-800 text-slate-900 dark:text-slate-100 focus:outline-none focus:ring-2 focus:ring-[#274eac]/20 focus:border-[#274eac] text-sm"
          />
        </div>

        <!-- Превью расчета доставки -->
        <div class="p-3.5 rounded-xl bg-[#eff4fe] dark:bg-blue-950/40 border border-[#bfdbfe] dark:border-blue-900/60 text-xs text-[#183375] dark:text-blue-200 space-y-1">
          <div class="flex justify-between">
            <span>Участников:</span>
            <strong>{{ orderDetail?.userSummaries.length || 0 }}</strong>
          </div>
          <div class="flex justify-between">
            <span>Доставка на каждого:</span>
            <strong>
              {{
                orderDetail?.userSummaries.length
                  ? formatPrice(Math.ceil((closeDeliveryCost || 0) / orderDetail.userSummaries.length))
                  : '0 ₽'
              }}
            </strong>
          </div>
        </div>

        <div class="flex items-center justify-end gap-3 pt-3 border-t border-slate-100 dark:border-slate-800">
          <button
            type="button"
            @click="closeCloseModal"
            class="px-4 py-2 text-sm font-medium text-slate-600 dark:text-slate-300 hover:bg-slate-100 dark:hover:bg-slate-800 rounded-xl transition cursor-pointer"
          >
            Отмена
          </button>
          <button
            @click="confirmCloseOrder"
            :disabled="closingOrder"
            class="inline-flex items-center gap-2 px-5 py-2 text-sm font-medium bg-rose-600 hover:bg-rose-700 text-white rounded-xl shadow-sm transition active:scale-95 cursor-pointer disabled:opacity-50"
          >
            <Loader2 v-if="closingOrder" class="w-4 h-4 animate-spin" />
            <span>Зафиксировать и закрыть</span>
          </button>
        </div>
      </div>
    </div>

    <!-- Модальное окно: Редактировать позицию -->
    <div
      v-if="showEditModal"
      class="fixed inset-0 z-50 flex items-center justify-center p-4 bg-slate-950/60 backdrop-blur-xs"
      @click.self="closeEditModal"
    >
      <div class="bg-white dark:bg-slate-900 rounded-3xl max-w-md w-full p-6 sm:p-8 shadow-2xl border border-slate-100 dark:border-slate-800 space-y-5 animate-in fade-in zoom-in-95 duration-150">
        <div class="flex items-center justify-between">
          <h3 class="text-lg font-bold text-slate-900 dark:text-slate-100">Редактировать блюдо</h3>
          <button @click="closeEditModal" class="p-1 rounded-lg text-slate-400 hover:text-slate-600 dark:hover:text-slate-200 hover:bg-slate-100 dark:hover:bg-slate-800 transition cursor-pointer">
            ✕
          </button>
        </div>

        <form @submit.prevent="confirmUpdateItem" class="space-y-4">
          <div>
            <label class="block text-xs font-semibold uppercase tracking-wider text-slate-600 dark:text-slate-400 mb-1.5">
              Название блюда
            </label>
            <input
              v-model="editItemDescription"
              type="text"
              required
              class="w-full px-4 py-2.5 rounded-xl border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-800 text-slate-900 dark:text-slate-100 text-sm focus:outline-none focus:ring-2 focus:ring-[#274eac]/20 focus:border-[#274eac]"
            />
          </div>

          <div>
            <label class="block text-xs font-semibold uppercase tracking-wider text-slate-600 dark:text-slate-400 mb-1.5">
              Цена (₽)
            </label>
            <input
              v-model.number="editItemPrice"
              type="number"
              min="0"
              step="1"
              required
              class="w-full px-4 py-2.5 rounded-xl border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-800 text-slate-900 dark:text-slate-100 text-sm focus:outline-none focus:ring-2 focus:ring-[#274eac]/20 focus:border-[#274eac]"
            />
          </div>

          <div class="flex items-center justify-end gap-3 pt-3 border-t border-slate-100 dark:border-slate-800">
            <button
              type="button"
              @click="closeEditModal"
              class="px-4 py-2 text-sm font-medium text-slate-600 dark:text-slate-300 hover:bg-slate-100 dark:hover:bg-slate-800 rounded-xl transition cursor-pointer"
            >
              Отмена
            </button>
            <button
              type="submit"
              :disabled="updatingItem"
              class="inline-flex items-center gap-2 px-5 py-2 text-sm font-medium bg-[#274eac] hover:bg-[#1f3f8d] text-white rounded-xl shadow-sm transition active:scale-95 cursor-pointer disabled:opacity-50"
            >
              <Loader2 v-if="updatingItem" class="w-4 h-4 animate-spin" />
              <span>Сохранить</span>
            </button>
          </div>
        </form>
      </div>
    </div>

    <!-- Модальное окно: Изменить комментарий к заказу -->
    <div
      v-if="showEditCommentModal"
      class="fixed inset-0 z-50 flex items-center justify-center p-4 bg-slate-950/60 backdrop-blur-xs"
      @click.self="closeEditCommentModal"
    >
      <div class="bg-white dark:bg-slate-900 rounded-3xl max-w-md w-full p-6 sm:p-8 shadow-2xl border border-slate-100 dark:border-slate-800 space-y-5 animate-in fade-in zoom-in-95 duration-150">
        <div class="flex items-center justify-between">
          <h3 class="text-lg font-bold text-slate-900 dark:text-slate-100">Комментарий к заказу</h3>
          <button @click="closeEditCommentModal" class="p-1 rounded-lg text-slate-400 hover:text-slate-600 dark:hover:text-slate-200 hover:bg-slate-100 dark:hover:bg-slate-800 transition cursor-pointer">
            ✕
          </button>
        </div>

        <form @submit.prevent="confirmUpdateComment" class="space-y-4">
          <div>
            <label class="block text-xs font-semibold uppercase tracking-wider text-slate-600 dark:text-slate-400 mb-1.5">
              Текст комментария
            </label>
            <textarea
              v-model="editCommentValue"
              rows="4"
              placeholder="Например: доставка ~40 минут, делим доставку поровну на всех"
              class="w-full px-4 py-2.5 rounded-xl border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-800 text-slate-900 dark:text-slate-100 text-sm focus:outline-none focus:ring-2 focus:ring-[#274eac]/20 focus:border-[#274eac] resize-none"
            ></textarea>
          </div>

          <div class="flex items-center justify-end gap-3 pt-3 border-t border-slate-100 dark:border-slate-800">
            <button
              type="button"
              @click="closeEditCommentModal"
              class="px-4 py-2 text-sm font-medium text-slate-600 dark:text-slate-300 hover:bg-slate-100 dark:hover:bg-slate-800 rounded-xl transition cursor-pointer"
            >
              Отмена
            </button>
            <button
              type="submit"
              :disabled="updatingComment"
              class="inline-flex items-center gap-2 px-5 py-2 text-sm font-medium bg-[#274eac] hover:bg-[#1f3f8d] text-white rounded-xl shadow-sm transition active:scale-95 cursor-pointer disabled:opacity-50"
            >
              <Loader2 v-if="updatingComment" class="w-4 h-4 animate-spin" />
              <span>Сохранить</span>
            </button>
          </div>
        </form>
      </div>
    </div>

    <!-- Модальное окно: Каталог меню ресторана -->
    <Teleport to="body">
      <div
        v-if="showMenuCatalogModal"
        class="fixed inset-0 z-40 flex items-center justify-center p-3 sm:p-5 bg-slate-950/60 backdrop-blur-xs"
        @click.self="showMenuCatalogModal = false"
      >
        <div class="bg-white dark:bg-slate-900 rounded-3xl max-w-4xl w-full max-h-[calc(100dvh-1.5rem)] sm:max-h-[calc(100dvh-2.5rem)] flex flex-col shadow-2xl border border-slate-200 dark:border-slate-800 animate-in fade-in zoom-in-95 duration-150 overflow-hidden">
        <!-- Шапка каталога -->
        <div class="p-5 sm:p-6 border-b border-slate-100 dark:border-slate-800 space-y-4">
          <div class="flex items-center justify-between">
            <div class="flex items-center gap-3">
              <div class="w-10 h-10 rounded-xl bg-blue-50 dark:bg-blue-950/60 text-[#274eac] dark:text-blue-300 flex items-center justify-center">
                <BookOpen class="w-5 h-5" />
              </div>
              <div>
                <h3 class="text-lg font-bold text-slate-900 dark:text-slate-100">
                  Меню {{ orderDetail?.order?.restaurant?.name || 'ресторана' }}
                </h3>
                <p class="text-xs text-slate-500 dark:text-slate-400">
                  Найдено {{ filteredCatalogDishes.length }} из {{ restaurantMenu.length }} позиций
                </p>
              </div>
            </div>
            <div class="flex items-center gap-2">
              <button
                type="button"
                data-catalog-order-badge
                @click="showMenuCatalogModal = false"
                class="inline-flex items-center gap-2 px-3 py-1.5 rounded-xl border text-xs font-semibold transition cursor-pointer"
                :class="[
                  myOrderSummary
                    ? 'bg-[#eff4fe] dark:bg-blue-950/60 border-[#bfdbfe] dark:border-blue-800/70 text-[#274eac] dark:text-blue-300 hover:bg-blue-100 dark:hover:bg-blue-900/60'
                    : 'bg-slate-50 dark:bg-slate-800 border-slate-200 dark:border-slate-700 text-slate-500 dark:text-slate-400',
                  landingPulse ? 'order-land-pulse' : '',
                ]"
                title="Перейти к вашему заказу"
              >
                <ShoppingBag class="w-3.5 h-3.5" />
                <span class="hidden sm:inline">Ваш заказ</span>
                <span
                  v-if="myOrderSummary"
                  class="px-1.5 py-0.5 rounded-md bg-[#274eac] text-white font-mono text-[11px] font-bold"
                >
                  {{ myOrderSummary.items.length }} · {{ formatPrice(myOrderSummary.totalAmount) }}
                </span>
              </button>
              <button
                @click="showMenuCatalogModal = false"
                class="p-2 rounded-xl text-slate-400 hover:text-slate-600 dark:hover:text-slate-200 hover:bg-slate-100 dark:hover:bg-slate-800 transition cursor-pointer"
              >
                <X class="w-5 h-5" />
              </button>
            </div>
          </div>

          <!-- Строка поиска по меню -->
          <div class="relative">
            <Search class="w-4 h-4 text-slate-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
            <input
              v-model="catalogSearchQuery"
              type="text"
              placeholder="Поиск по названию или ингредиентам (например, шаурма, пепперони)..."
              class="w-full pl-10 pr-4 py-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 text-slate-900 dark:text-slate-100 placeholder-slate-400 text-sm focus:outline-none focus:ring-2 focus:ring-[#274eac]/20 focus:border-[#274eac]"
            />
            <button
              v-if="catalogSearchQuery"
              type="button"
              @click="catalogSearchQuery = ''"
              class="absolute right-3 top-1/2 -translate-y-1/2 text-slate-400 hover:text-slate-600 dark:hover:text-slate-200 text-xs cursor-pointer"
            >
              Очистить
            </button>
          </div>

          <!-- Категории (горизонтальная прокрутка) -->
          <div class="flex items-center gap-1.5 overflow-x-auto pb-1 text-xs no-scrollbar">
            <button
              v-for="cat in catalogCategories"
              :key="cat"
              type="button"
              @click="selectedCatalogCategory = cat"
              class="px-3 py-1.5 rounded-xl font-medium shrink-0 transition cursor-pointer"
              :class="selectedCatalogCategory === cat
                ? 'bg-[#274eac] text-white shadow-xs'
                : 'bg-slate-100 dark:bg-slate-800 text-slate-600 dark:text-slate-400 hover:bg-slate-200 dark:hover:bg-slate-700'"
            >
              {{ cat }}
            </button>
          </div>
        </div>

        <!-- Список карточек блюд -->
        <div class="p-5 sm:p-6 overflow-y-auto flex-1">
          <div v-if="loadingMenu" class="py-20 flex flex-col items-center justify-center gap-3 text-slate-400">
            <Loader2 class="w-8 h-8 animate-spin text-[#274eac] dark:text-blue-400" />
            <span class="text-sm font-medium">Загрузка меню ресторана...</span>
          </div>
          <div v-else-if="filteredCatalogDishes.length === 0" class="py-12 text-center text-slate-400 dark:text-slate-500">
            По вашему запросу ничего не найдено
          </div>
          <div v-else class="grid grid-cols-1 sm:grid-cols-2 md:grid-cols-3 gap-4">
            <div
              v-for="dish in filteredCatalogDishes"
              :key="dish.externalId || dish.title"
              class="border border-slate-200/80 dark:border-slate-800 rounded-2xl p-3 flex flex-col justify-between hover:border-[#bfdbfe] dark:hover:border-blue-800/80 hover:shadow-md transition bg-white dark:bg-slate-800/60 group"
            >
              <div class="space-y-2">
                <button
                  type="button"
                  @click="openDishCustomizer(dish)"
                  class="relative block w-full aspect-4/3 rounded-xl overflow-hidden bg-slate-100 dark:bg-slate-700/60 cursor-pointer focus:outline-none focus:ring-2 focus:ring-[#274eac]/40"
                  :title="`Открыть настройку: ${dish.title || dish.name}`"
                >
                  <img
                    v-if="dish.imageUrl"
                    :src="dish.imageUrl"
                    :alt="dish.title || dish.name"
                    class="w-full h-full object-cover group-hover:scale-105 transition duration-300"
                    loading="lazy"
                  />
                  <div v-else class="w-full h-full flex items-center justify-center text-slate-300 dark:text-slate-600">
                    <UtensilsCrossed class="w-10 h-10" />
                  </div>
                  <span
                    v-if="dish.weight"
                    class="absolute bottom-2 right-2 px-2 py-0.5 rounded-md bg-black/60 backdrop-blur-xs text-white text-[11px] font-medium"
                  >
                    {{ dish.weight }}
                  </span>
                </button>
                <div
                  @click="openDishCustomizer(dish)"
                  class="cursor-pointer"
                >
                  <div class="text-xs text-slate-400 font-medium">{{ dish.category }}</div>
                  <h4 class="font-bold text-slate-900 dark:text-slate-100 text-sm line-clamp-1 group-hover:text-[#274eac] dark:group-hover:text-blue-300">
                    {{ dish.title || dish.name }}
                  </h4>
                  <p v-if="dish.description" class="text-xs text-slate-500 dark:text-slate-400 line-clamp-2 mt-1">
                    {{ dish.description }}
                  </p>
                </div>
              </div>

              <div class="pt-3 mt-3 border-t border-slate-100 dark:border-slate-700/60 flex items-center justify-between gap-2">
                <div class="text-base font-extrabold font-mono text-slate-900 dark:text-slate-100">
                  {{ dish.price }} ₽
                </div>
                <button
                  type="button"
                  @click="onSelectDish(dish)"
                  class="px-3 py-1.5 text-xs font-semibold rounded-xl bg-[#274eac] hover:bg-[#1f3f8d] text-white shadow-xs transition active:scale-95 cursor-pointer flex items-center gap-1.5"
                >
                  <SlidersHorizontal v-if="(dish.variants && dish.variants.length > 0) || (dish.optionCategories && dish.optionCategories.length > 0)" class="w-3.5 h-3.5" />
                  <span>{{ (dish.variants && dish.variants.length > 0) || (dish.optionCategories && dish.optionCategories.length > 0) ? 'Настроить' : 'Выбрать' }}</span>
                </button>
              </div>
            </div>
          </div>
        </div>
      </div>
      </div>
    </Teleport>

    <!-- Модальное окно: Настройка параметров блюда (размер, соус, добавки и др.) -->
    <DishCustomizerModal
      :is-open="showCustomizerModal"
      :dish="customizingDish"
      @close="showCustomizerModal = false"
      @add="onCustomizerAdd"
    />

    <!-- Летающая пилюля при добавлении блюда -->
    <Teleport to="body">
      <div
        v-if="flyingPill"
        ref="flyingPillRef"
        class="fixed top-0 left-0 z-[70] pointer-events-none will-change-transform"
        :style="{ transform: `translate3d(${flyingPill.startX}px, ${flyingPill.startY}px, 0) translate(-50%, -50%)` }"
      >
        <div class="flex items-center gap-2.5 pl-1.5 pr-3 py-1.5 rounded-full bg-[#274eac] text-white shadow-2xl shadow-[#274eac]/40 border border-white/25 text-xs font-semibold max-w-[280px]">
          <img
            v-if="flyingPill.imageUrl"
            :src="flyingPill.imageUrl"
            alt=""
            class="w-6 h-6 rounded-full object-cover shrink-0 bg-white/10"
          />
          <div v-else class="w-6 h-6 rounded-full bg-white/15 flex items-center justify-center shrink-0">
            <UtensilsCrossed class="w-3.5 h-3.5" />
          </div>
          <span class="truncate">{{ flyingPill.title }}</span>
          <span class="px-1.5 py-0.5 rounded-full bg-white/20 font-mono text-[11px] shrink-0">
            {{ flyingPill.price }} ₽
          </span>
        </div>
      </div>
    </Teleport>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted, computed, nextTick } from 'vue';
import { useRoute } from 'vue-router';
import { useOrderStore } from '@/stores/orders';
import { useAuthStore } from '@/stores/auth';
import { useToastStore } from '@/stores/toast';
import { storeToRefs } from 'pinia';
import UserAvatar from '@/components/UserAvatar.vue';
import DishCustomizerModal from '@/components/DishCustomizerModal.vue';
import {
  formatPrice,
  formatDateTime,
  formatTimeRemaining,
  isDeadlinePassed,
  getFaviconUrl,
} from '@/utils/format';
import type { OrderItemResponse, DishSuggestionDto, ParsedMenuItemDto } from '@/types';
import api from '@/api/client';
import {
  ArrowLeft,
  RefreshCw,
  Loader2,
  AlertCircle,
  ExternalLink,
  User as UserIcon,
  Clock,
  CreditCard,
  Copy,
  MessageSquare,
  Plus,
  Users,
  UtensilsCrossed,
  CheckCircle2,
  CheckCheck,
  Circle,
  Star,
  Pencil,
  Trash2,
  History,
  BookOpen,
  Search,
  X,
  SlidersHorizontal,
  ShoppingBag,
} from 'lucide-vue-next';

const route = useRoute();
const orderId = Number(route.params.id);

const orderStore = useOrderStore();
const authStore = useAuthStore();
const toastStore = useToastStore();

const { currentOrder, loading, error } = storeToRefs(orderStore);
const orderDetail = computed(() => currentOrder.value);

const sortedUserSummaries = computed(() => {
  if (!orderDetail.value?.userSummaries) return [];
  const currentUserId = authStore.user?.id;
  if (!currentUserId) return orderDetail.value.userSummaries;

  return [...orderDetail.value.userSummaries].sort((a, b) => {
    const isMeA = a.userId === currentUserId;
    const isMeB = b.userId === currentUserId;
    if (isMeA && !isMeB) return -1;
    if (!isMeA && isMeB) return 1;
    return 0;
  });
});

const myOrderSummary = computed(() => {
  const currentUserId = authStore.user?.id;
  if (!currentUserId || !orderDetail.value?.userSummaries) return null;
  return orderDetail.value.userSummaries.find((s) => s.userId === currentUserId) || null;
});

interface FlyingPillState {
  title: string;
  imageUrl?: string;
  price: number;
  startX: number;
  startY: number;
}

const flyingPill = ref<FlyingPillState | null>(null);
const flyingPillRef = ref<HTMLElement | null>(null);
const landingPulse = ref(false);

async function launchFlyingPill(meta: FlyingPillState) {
  flyingPill.value = meta;
  await nextTick();

  const el = flyingPillRef.value;
  if (!el) {
    flyingPill.value = null;
    return;
  }

  // Цель перелёта: бейдж «Ваш заказ» в открытом каталоге или карточка «Ваш заказ» на странице
  const targetEl = showMenuCatalogModal.value
    ? (document.querySelector('[data-catalog-order-badge]') as HTMLElement | null)
    : (document.querySelector('[data-my-order-card="true"]') as HTMLElement | null);

  let endX = window.innerWidth / 2;
  let endY = window.innerHeight - 100;
  if (targetEl) {
    const rect = targetEl.getBoundingClientRect();
    endX = rect.left + rect.width / 2;
    endY = rect.top + rect.height / 2;
  }

  const anim = el.animate(
    [
      {
        transform: `translate3d(${meta.startX}px, ${meta.startY}px, 0) translate(-50%, -50%) scale(0.75)`,
        opacity: 0,
        easing: 'cubic-bezier(0.22, 1, 0.36, 1)',
      },
      {
        transform: `translate3d(${meta.startX}px, ${meta.startY - 10}px, 0) translate(-50%, -50%) scale(1.22)`,
        opacity: 1,
        offset: 0.34,
        easing: 'ease-in-out',
      },
      {
        transform: `translate3d(${meta.startX}px, ${meta.startY - 12}px, 0) translate(-50%, -50%) scale(1.2)`,
        opacity: 1,
        offset: 0.42,
        easing: 'cubic-bezier(0.4, 0, 0.2, 1)',
      },
      {
        transform: `translate3d(${endX}px, ${endY}px, 0) translate(-50%, -50%) scale(0.55)`,
        opacity: 1,
        offset: 0.9,
        easing: 'ease-in',
      },
      {
        transform: `translate3d(${endX}px, ${endY}px, 0) translate(-50%, -50%) scale(0.25)`,
        opacity: 0,
      },
    ],
    {
      duration: 1550,
      fill: 'forwards',
    }
  );

  anim.onfinish = () => {
    flyingPill.value = null;
    landingPulse.value = false;
    requestAnimationFrame(() => {
      landingPulse.value = true;
      setTimeout(() => {
        landingPulse.value = false;
      }, 600);
    });
  };
}

const isCreator = computed(() => {
  return (
    authStore.user &&
    orderDetail.value &&
    authStore.user.id === orderDetail.value.order.createdBy.id
  );
});

const isOrderClosed = computed(() => {
  const o = orderDetail.value?.order;
  if (!o) return false;
  return Boolean(o.closed ?? o.isClosed);
});

const isOrderAccepting = computed(() => {
  const o = orderDetail.value?.order;
  if (!o) return false;
  return Boolean(o.acceptingOrders ?? o.isAcceptingOrders);
});

// Добавление блюд (ручной ввод)
const manualItemDescription = ref('');
const manualPrice = ref<number | null>(null);
const addingItem = ref(false);

// Подсказки блюд из предыдущих заказов по текущему ресторану
const dishSuggestions = ref<DishSuggestionDto[]>([]);
const loadingSuggestions = ref(false);

const filteredSuggestions = computed(() => {
  const query = manualItemDescription.value.trim().toLowerCase();
  if (!query) return dishSuggestions.value;
  return dishSuggestions.value.filter((d) =>
    d.itemDescription.toLowerCase().includes(query)
  );
});

function applySuggestion(dish: DishSuggestionDto) {
  manualItemDescription.value = dish.itemDescription;
  if (dish.price !== undefined && dish.price !== null) {
    manualPrice.value = dish.price;
  }
}

async function loadSuggestions(restaurantId: number) {
  loadingSuggestions.value = true;
  try {
    dishSuggestions.value = await orderStore.fetchPreviousDishes(restaurantId);
  } catch (err) {
    console.error('Failed to load dish suggestions', err);
  } finally {
    loadingSuggestions.value = false;
  }
}

// Модалка закрытия заказа
const showCloseModal = ref(false);
const closeDeliveryCost = ref<number>(0);
const closingOrder = ref(false);

// Модалка редактирования позиции
const showEditModal = ref(false);
const editingItemId = ref<number | null>(null);
const editItemDescription = ref('');
const editItemPrice = ref<number>(0);
const updatingItem = ref(false);

// Модалка редактирования комментария
const showEditCommentModal = ref(false);
const editCommentValue = ref('');
const updatingComment = ref(false);

// Меню ресторана (API провайдер / парсинг)
const restaurantMenu = ref<ParsedMenuItemDto[]>([]);
const loadingMenu = ref(false);
const showMenuDropdown = ref(false);
const showMenuCatalogModal = ref(false);
const catalogSearchQuery = ref('');
const selectedCatalogCategory = ref<string>('Все');

// Быстрый поиск по меню ресторана
const menuQuickSearch = ref('');
const showMenuQuickDropdown = ref(false);

const quickSearchResults = computed(() => {
  const q = menuQuickSearch.value.trim().toLowerCase();
  if (!restaurantMenu.value.length) return [];
  if (!q) {
    return restaurantMenu.value.slice(0, 8);
  }
  return restaurantMenu.value
    .filter((d) => {
      const title = (d.title || d.name || '').toLowerCase();
      const desc = (d.description || '').toLowerCase();
      const cat = (d.category || '').toLowerCase();
      return title.includes(q) || desc.includes(q) || cat.includes(q);
    })
    .slice(0, 8);
});

function handleQuickPickDish(dish: ParsedMenuItemDto) {
  showMenuQuickDropdown.value = false;
  menuQuickSearch.value = '';
  onSelectDish(dish);
}

function onQuickSearchBlur() {
  setTimeout(() => {
    showMenuQuickDropdown.value = false;
  }, 250);
}

function openCatalogWithCategory(cat: string) {
  selectedCatalogCategory.value = cat;
  showMenuCatalogModal.value = true;
}

// Настройка блюда (модификаторы, размеры, добавки)
const showCustomizerModal = ref(false);
const customizingDish = ref<ParsedMenuItemDto | null>(null);

function formatDishName(dish: ParsedMenuItemDto): string {
  const rawName = (dish.title || dish.name).trim();
  const category = (dish.category || '').trim();
  if (category && !rawName.toLowerCase().startsWith(category.toLowerCase())) {
    return `${category} - ${rawName}`;
  }
  return rawName;
}

const matchedDishWithCustomization = computed(() => {
  const desc = manualItemDescription.value.trim().toLowerCase();
  if (!desc || !restaurantMenu.value.length) return null;
  return (
    restaurantMenu.value.find((d) => {
      const title = (d.title || d.name || '').toLowerCase();
      const hasVars = d.variants && d.variants.length > 0;
      const hasOpts = d.optionCategories && d.optionCategories.length > 0;
      return (hasVars || hasOpts) && (title === desc || desc.startsWith(title));
    }) || null
  );
});

const menuAutocompleteResults = computed(() => {
  const query = manualItemDescription.value.trim().toLowerCase();
  if (query.length < 2 || !restaurantMenu.value.length) return [];
  return restaurantMenu.value
    .filter((dish) => {
      const title = (dish.title || dish.name || '').toLowerCase();
      const desc = (dish.description || '').toLowerCase();
      return title.includes(query) || desc.includes(query);
    })
    .slice(0, 6);
});

const catalogCategories = computed(() => {
  const set = new Set<string>();
  restaurantMenu.value.forEach((d) => {
    if (d.category) set.add(d.category);
  });
  return ['Все', ...Array.from(set)];
});

const filteredCatalogDishes = computed(() => {
  let list = restaurantMenu.value;
  if (selectedCatalogCategory.value !== 'Все') {
    list = list.filter((d) => d.category === selectedCatalogCategory.value);
  }
  const q = catalogSearchQuery.value.trim().toLowerCase();
  if (q) {
    list = list.filter((d) => {
      const title = (d.title || d.name || '').toLowerCase();
      const desc = (d.description || '').toLowerCase();
      return title.includes(q) || desc.includes(q);
    });
  }
  return list;
});

async function loadRestaurantMenu(restaurantId: number) {
  loadingMenu.value = true;
  try {
    const resp = await api.get<ParsedMenuItemDto[]>(`/restaurants/${restaurantId}/menu`);
    restaurantMenu.value = resp.data || [];
  } catch (err) {
    console.error('Failed to load restaurant menu', err);
    restaurantMenu.value = [];
  } finally {
    loadingMenu.value = false;
  }
}

function selectMenuItem(dish: ParsedMenuItemDto) {
  manualItemDescription.value = formatDishName(dish);
  if (dish.price !== undefined && dish.price !== null) {
    manualPrice.value = dish.price;
  }
  showMenuDropdown.value = false;
  showMenuCatalogModal.value = false;
}

function openDishCustomizer(dish: ParsedMenuItemDto) {
  customizingDish.value = dish;
  showCustomizerModal.value = true;
  showMenuDropdown.value = false;
  showMenuQuickDropdown.value = false;
}

async function onSelectDish(dish: ParsedMenuItemDto) {
  const hasVariants = dish.variants && dish.variants.length > 0;
  const hasOptions = dish.optionCategories && dish.optionCategories.length > 0;

  if (hasVariants || hasOptions) {
    customizingDish.value = dish;
    showCustomizerModal.value = true;
    showMenuDropdown.value = false;
    showMenuQuickDropdown.value = false;
  } else {
    // Если у ресторана есть меню — добавляем позицию сразу в заказ без ручного ввода
    if (restaurantMenu.value.length > 0) {
      const desc = formatDishName(dish);
      addingItem.value = true;
      try {
        let externalData: string | undefined = undefined;
        if (dish.rawData) {
          const grilnicaCartItem = {
            product: dish.rawData,
            count: 1,
            price: dish.price,
            allOptionPrice: 0,
            fullPrice: dish.price,
            maxCountInOrder: 50,
            productId: null,
            productVariantId: null,
            selectedOptions: [],
            selectedProductId: typeof crypto !== 'undefined' && crypto.randomUUID ? crypto.randomUUID() : Math.random().toString(36).substring(2),
          };
          externalData = JSON.stringify(grilnicaCartItem);
        }

        await orderStore.addItem(orderId, {
          itemDescription: desc,
          price: dish.price,
          externalData,
        });
        toastStore.success(`Добавлено: ${desc}`);
        showMenuDropdown.value = false;
        showMenuQuickDropdown.value = false;
        showMenuCatalogModal.value = false;
      } catch (err: any) {
        toastStore.error(err.response?.data?.message || 'Не удалось добавить блюдо');
      } finally {
        addingItem.value = false;
      }
    } else {
      selectMenuItem(dish);
    }
  }
}

async function onCustomizerAdd(item: {
  itemDescription: string;
  price: number;
  externalData?: string;
  flyMeta?: {
    title: string;
    imageUrl?: string;
    price: number;
    startX: number;
    startY: number;
  };
}) {
  if (item.flyMeta) {
    launchFlyingPill(item.flyMeta);
    setTimeout(() => {
      showCustomizerModal.value = false;
      customizingDish.value = null;
    }, 360);
  } else {
    showCustomizerModal.value = false;
    customizingDish.value = null;
  }

  addingItem.value = true;
  try {
    await orderStore.addItem(orderId, {
      itemDescription: item.itemDescription,
      price: item.price,
      externalData: item.externalData,
    });
    toastStore.success(`Добавлено: ${item.itemDescription}`);

    const existingIndex = dishSuggestions.value.findIndex(
      (d) => d.itemDescription.toLowerCase() === item.itemDescription.toLowerCase()
    );
    if (existingIndex >= 0) {
      dishSuggestions.value.splice(existingIndex, 1);
    }
    dishSuggestions.value.unshift({
      itemDescription: item.itemDescription,
      price: item.price,
    });
  } catch (err: any) {
    toastStore.error(err.response?.data?.message || 'Не удалось добавить блюдо');
  } finally {
    addingItem.value = false;
  }
}

function onManualDescriptionBlur() {
  setTimeout(() => {
    showMenuDropdown.value = false;
  }, 200);
}

async function loadOrder() {
  try {
    await orderStore.fetchOrderDetail(orderId);
    if (orderDetail.value?.order?.restaurant?.id) {
      await Promise.allSettled([
        loadSuggestions(orderDetail.value.order.restaurant.id),
        loadRestaurantMenu(orderDetail.value.order.restaurant.id),
      ]);
    }
  } catch (err) {
    console.error('Failed to load order detail', err);
  }
}

async function toggleAccepting() {
  try {
    await orderStore.toggleAccepting(orderId);
    toastStore.success('Статус приёма заказов изменён');
  } catch (err: any) {
    toastStore.error(err.response?.data?.message || 'Ошибка изменения статуса');
  }
}

function openCloseModal() {
  closeDeliveryCost.value = 0;
  showCloseModal.value = true;
}

function closeCloseModal() {
  showCloseModal.value = false;
}

async function confirmCloseOrder() {
  closingOrder.value = true;
  try {
    await orderStore.closeOrder(orderId, closeDeliveryCost.value || 0);
    toastStore.success('Заказ успешно завершён!');
    closeCloseModal();
  } catch (err: any) {
    toastStore.error(err.response?.data?.message || 'Не удалось завершить заказ');
  } finally {
    closingOrder.value = false;
  }
}

function copyPaymentData() {
  if (orderDetail.value?.order.paymentData) {
    navigator.clipboard.writeText(orderDetail.value.order.paymentData);
    toastStore.success('Реквизиты скопированы в буфер обмена');
  }
}

async function submitManualItem() {
  if (!manualItemDescription.value.trim() || manualPrice.value === null) return;

  addingItem.value = true;
  const desc = manualItemDescription.value.trim();
  const price = manualPrice.value;

  try {
    await orderStore.addItem(orderId, {
      itemDescription: desc,
      price: price,
    });
    toastStore.success(`Добавлено: ${desc}`);

    // Добавляем или перемещаем наверх в списке подсказок
    const existingIndex = dishSuggestions.value.findIndex(
      (d) => d.itemDescription.toLowerCase() === desc.toLowerCase()
    );
    if (existingIndex >= 0) {
      dishSuggestions.value.splice(existingIndex, 1);
    }
    dishSuggestions.value.unshift({
      itemDescription: desc,
      price: price,
    });

    manualItemDescription.value = '';
    manualPrice.value = null;
  } catch (err: any) {
    toastStore.error(err.response?.data?.message || 'Не удалось добавить блюдо');
  } finally {
    addingItem.value = false;
  }
}

function spawnPayCoins(event?: MouseEvent) {
  if (typeof document === 'undefined') return;

  let originX = window.innerWidth / 2;
  let originY = window.innerHeight / 2;
  if (event?.currentTarget instanceof HTMLElement) {
    const rect = event.currentTarget.getBoundingClientRect();
    originX = rect.left + rect.width / 2;
    originY = rect.top + rect.height / 2;
  } else if (event) {
    originX = event.clientX;
    originY = event.clientY;
  }

  const container = document.createElement('div');
  container.style.cssText =
    'position:fixed;inset:0;pointer-events:none;z-index:80;overflow:hidden;';
  document.body.appendChild(container);

  const count = 26;
  const gravity = 820; // px/s^2

  for (let i = 0; i < count; i++) {
    const isCoin = i < 16;
    const el = document.createElement('span');

    if (isCoin) {
      el.textContent = '₽';
      el.style.cssText = `
        position:fixed;
        left:${originX}px;
        top:${originY}px;
        width:20px;
        height:20px;
        margin-left:-10px;
        margin-top:-10px;
        border-radius:9999px;
        background:linear-gradient(135deg,#fde047,#f59e0b);
        color:#78350f;
        border:1.5px solid #fef08a;
        box-shadow:0 2px 6px rgba(245,158,11,0.45);
        display:flex;
        align-items:center;
        justify-content:center;
        font-size:11px;
        font-weight:800;
        opacity:0;
        will-change:transform,opacity;
      `;
    } else {
      el.textContent = Math.random() > 0.4 ? '✦' : '•';
      const isEmerald = Math.random() > 0.35;
      el.style.cssText = `
        position:fixed;
        left:${originX}px;
        top:${originY}px;
        margin-left:-6px;
        margin-top:-6px;
        color:${isEmerald ? '#10b981' : '#fbbf24'};
        font-size:${11 + Math.round(Math.random() * 5)}px;
        font-weight:800;
        opacity:0;
        will-change:transform,opacity;
      `;
    }

    container.appendChild(el);

    // Фонтан: вылет вверх в конусе ±36° с параболической гравитацией
    const spreadDeg = (Math.random() * 72 - 36);
    const angleRad = (-90 + spreadDeg) * (Math.PI / 180);
    const speed = 260 + Math.random() * 190; // px/s
    const vx = Math.cos(angleRad) * speed;
    const vy = Math.sin(angleRad) * speed;
    const totalSpin = (vx >= 0 ? 1 : -1) * (180 + Math.random() * 260);
    const peakScale = 0.85 + Math.random() * 0.3;
    const delay = Math.round(Math.random() * 240);
    const durationSec = 0.95 + Math.random() * 0.35;

    const steps = 12;
    const keyframes: Keyframe[] = [];
    for (let s = 0; s <= steps; s++) {
      const p = s / steps;
      const t = p * durationSec;
      const x = vx * t;
      const y = vy * t + 0.5 * gravity * t * t;
      const rot = totalSpin * p;
      const scale = p < 0.15 ? 0.4 + (p / 0.15) * (peakScale - 0.4) : peakScale * (1 - p * 0.25);
      const opacity = p < 0.08 ? p / 0.08 : p > 0.72 ? Math.max(0, 1 - (p - 0.72) / 0.28) : 1;

      keyframes.push({
        transform: `translate3d(${x.toFixed(1)}px, ${y.toFixed(1)}px, 0) scale(${scale.toFixed(2)}) rotate(${rot.toFixed(0)}deg)`,
        opacity: Number(opacity.toFixed(2)),
        offset: p,
      });
    }

    el.animate(keyframes, {
      duration: Math.round(durationSec * 1000),
      delay,
      easing: 'linear',
      fill: 'both',
    });
  }

  setTimeout(() => {
    container.remove();
  }, 1700);
}

async function togglePaid(itemId: number, event?: MouseEvent, celebrate = false) {
  if (celebrate) {
    spawnPayCoins(event);
  }
  try {
    await orderStore.togglePaid(itemId);
  } catch (err: any) {
    toastStore.error(err.response?.data?.message || 'Ошибка переключения оплаты');
  }
}

async function toggleAdded(itemId: number) {
  try {
    await orderStore.toggleAdded(itemId);
  } catch (err: any) {
    toastStore.error(err.response?.data?.message || 'Ошибка отметки в чеке');
  }
}

async function rateItem(itemId: number, rating: number) {
  try {
    await orderStore.rateItem(itemId, rating);
    toastStore.success(`Оценка ${rating} поставлена`);
  } catch (err: any) {
    toastStore.error(err.response?.data?.message || 'Ошибка сохранения оценки');
  }
}

async function markUserPaid(userId: number, event?: MouseEvent) {
  spawnPayCoins(event);
  try {
    await orderStore.markUserPaid(orderId, userId);
    if (isCreator.value && userId === authStore.user?.id) {
      await orderStore.toggleUserPaymentVerified(orderId, userId);
    }
    toastStore.success('Оплата отмечена');
  } catch (err: any) {
    toastStore.error(err.response?.data?.message || 'Ошибка отметки оплаты');
  }
}

async function togglePaymentVerified(itemId: number) {
  try {
    await orderStore.togglePaymentVerified(itemId);
  } catch (err: any) {
    toastStore.error(err.response?.data?.message || 'Ошибка проверки оплаты');
  }
}

async function toggleUserPaymentVerified(userId: number) {
  try {
    await orderStore.toggleUserPaymentVerified(orderId, userId);
    toastStore.success('Статус проверки оплаты обновлен');
  } catch (err: any) {
    toastStore.error(err.response?.data?.message || 'Ошибка проверки оплаты');
  }
}

async function markUserAdded(userId: number) {
  try {
    await orderStore.markUserAdded(orderId, userId);
    toastStore.success('Позиции пользователя отмечены в чеке');
  } catch (err: any) {
    toastStore.error(err.response?.data?.message || 'Ошибка отметки позиций');
  }
}

function canEditItem(item: OrderItemResponse) {
  return (
    authStore.user &&
    authStore.user.id === item.userId &&
    !isOrderClosed.value
  );
}

function canDeleteItem(item: OrderItemResponse) {
  return (
    authStore.user &&
    (authStore.user.id === item.userId || isCreator.value) &&
    !isOrderClosed.value
  );
}

function openEditModal(item: OrderItemResponse) {
  editingItemId.value = item.id;
  editItemDescription.value = item.itemDescription;
  editItemPrice.value = item.price;
  showEditModal.value = true;
}

function closeEditModal() {
  showEditModal.value = false;
  editingItemId.value = null;
}

async function confirmUpdateItem() {
  if (!editingItemId.value || !editItemDescription.value.trim()) return;

  updatingItem.value = true;
  try {
    await orderStore.updateItem(editingItemId.value, {
      itemDescription: editItemDescription.value.trim(),
      price: editItemPrice.value,
    });
    toastStore.success('Блюдо обновлено');
    closeEditModal();
  } catch (err: any) {
    toastStore.error(err.response?.data?.message || 'Не удалось обновить блюдо');
  } finally {
    updatingItem.value = false;
  }
}

async function deleteItem(itemId: number) {
  if (!confirm('Удалить эту позицию из заказа?')) return;

  try {
    await orderStore.deleteItem(itemId);
    toastStore.success('Позиция удалена');
  } catch (err: any) {
    toastStore.error(err.response?.data?.message || 'Не удалось удалить блюдо');
  }
}

function openEditCommentModal() {
  editCommentValue.value = orderDetail.value?.order.comment || '';
  showEditCommentModal.value = true;
}

function closeEditCommentModal() {
  showEditCommentModal.value = false;
}

async function confirmUpdateComment() {
  updatingComment.value = true;
  try {
    await orderStore.updateComment(orderId, editCommentValue.value.trim());
    toastStore.success('Комментарий к заказу обновлён');
    closeEditCommentModal();
  } catch (err: any) {
    toastStore.error(err.response?.data?.message || 'Не удалось обновить комментарий');
  } finally {
    updatingComment.value = false;
  }
}

onMounted(loadOrder);
</script>

<style scoped>
@keyframes order-land-pulse {
  0% {
    transform: scale(1);
    box-shadow: 0 0 0 0 rgba(39, 78, 172, 0.45);
  }
  40% {
    transform: scale(1.04);
    box-shadow: 0 0 0 10px rgba(39, 78, 172, 0);
  }
  100% {
    transform: scale(1);
    box-shadow: 0 0 0 0 rgba(39, 78, 172, 0);
  }
}

.order-land-pulse {
  animation: order-land-pulse 560ms cubic-bezier(0.34, 1.56, 0.64, 1);
}
</style>
